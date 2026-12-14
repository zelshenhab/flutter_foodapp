import { supabase } from "../../../core/config/supabase";
import * as cartSvc from "../cart/cart.service";
import { assertOrderable } from "../menu/menu.service";
import { assertBranchOpen } from "../../../dashboard/modules/branches";
import { getAppSettings } from "../../../dashboard/modules/settings";
import { addStatusHistory } from "../../../dashboard/modules/orders";
import { recordOrderPromo } from "../promos/promo.service";

/** Adds the branch name/street to the address the app sent (by branch code). */
async function withBranchName(address: any) {
  const a = address && typeof address === "object" ? { ...address } : { text: "N/A" };
  const code = typeof a.branchId === "string" ? a.branchId.trim() : "";
  if (!code) return a;
  try {
    const { data } = await supabase.from("Branch").select("name, street").eq("code", code).maybeSingle();
    if (data) {
      a.branchName = data.name;
      a.branchStreet = data.street;
    }
  } catch {
    /* the code is still there */
  }
  return a;
}

/* ======================================================
   HELPERS
====================================================== */

function getMenuItem(ci: any) {
  if (!ci.MenuItem || typeof ci.MenuItem !== "object") {
    throw {
      status: 400,
      message: "One or more items are no longer available",
    };
  }

  return ci.MenuItem;
}

function round2(value: number): number {
  return Math.round(value * 100) / 100;
}

/* ======================================================
   PREVIEW
====================================================== */

export async function preview(userId: number) {
  return cartSvc.getCart(userId);
}

/* ======================================================
   CREATE ORDER
====================================================== */

export async function createOrder(
  userId: number,
  input: {
    paymentMethod: "cod" | "card";
    address: any;
    notes?: string;
  }
) {
  /* -----------------------------------------
   * 1. LOAD CART
   * --------------------------------------- */

  const cartRec = await cartSvc.getCartRecord(userId);
  const cart = await cartSvc.getCart(userId);


  if (!cart.items.length) {
    throw {
      status: 400,
      message: "Cart is empty",
    };
  }

  // The branch may have closed while the customer was choosing.
  await assertBranchOpen(input.address?.branchId);

  // Minimum order set in the dashboard (before discounts).
  const { minOrder } = await getAppSettings();
  if (Number(minOrder) > 0 && Number(cart.subtotal) < Number(minOrder)) {
    throw {
      status: 400,
      message: `Минимальная сумма заказа: ${Number(minOrder)} ₽`,
    };
  }

  // Keep the branch's name with the order, so the kitchen and the dashboard
  // always see which shop it is for (even if the branch is renamed later).
  const address = await withBranchName(input.address);

  // Something may have been marked "sold out" after it went into the cart.
  await assertOrderable(cart.items.map((it: any) => Number(it.menuItemId)));

  const subtotal = Number(cart.subtotal);
  const promoDiscount = Number(cart.discount);
  const pointsDiscount = Number(cart.pointsDiscount);
  const deliveryFee = Number(cart.deliveryFee);

  const totalDiscount = round2(
    promoDiscount + pointsDiscount
  );

  const finalTotal = round2(
    Math.max(
      0,
      subtotal - totalDiscount + deliveryFee
    )
  );

  if (Math.abs(finalTotal - Number(cart.total)) > 0.01) {
    console.error("❌ CART TOTAL MISMATCH", {
      subtotal,
      promoDiscount,
      pointsDiscount,
      totalDiscount,
      deliveryFee,
      cartTotal: cart.total,
      finalTotal,
    });

    throw {
      status: 400,
      message: "Invalid cart total",
    };
  }

  /* -----------------------------------------
   * 2. CREATE ORDER
   * --------------------------------------- */

  const { data: order, error: orderError } =
    await supabase
      .from("Order")
      .insert({
        userId,
        status: "pending",
        paymentMethod: input.paymentMethod,
        paymentStatus:
          input.paymentMethod === "cod"
            ? "unpaid"
            : "pending",

        subtotal,
        discount: totalDiscount,
        deliveryFee,
        total: finalTotal,

        pointsUsed: Number(cart.appliedPoints ?? 0),

        addressSnapshot: address,

        promoCode: cart.promoCode ?? null,
        notes: input.notes ?? null,
      })
      .select()
      .single();

  if (orderError || !order) {
    console.error(
      "❌ ORDER INSERT ERROR:",
      orderError
    );

    throw {
      status: 500,
      message: "Failed to create order",
    };
  }

  /* -----------------------------------------
   * 3. LOAD CART ITEMS
   * --------------------------------------- */

  const {
    data: cartItems,
    error: cartItemsError,
  } = await supabase
    .from("CartItem")
    .select(
      `
      id,
      menuItemId,
      quantity,
      unitPriceSnapshot,
      lineTotal,
      MenuItem (
        id,
        title
      )
    `
    )
    .eq("cartId", cartRec.id)
    .order("id", { ascending: true });


  if (cartItemsError || !cartItems?.length) {
    console.error(
      "❌ CART ITEMS ERROR:",
      cartItemsError
    );

    throw {
      status: 500,
      message: "Failed to fetch cart items",
    };
  }

  /* -----------------------------------------
   * 4. CREATE ORDER ITEMS
   * --------------------------------------- */

  const orderItems = cartItems.map((ci) => {
    const menuItem = getMenuItem(ci);

    return {
      orderId: order.id,
      menuItemId: ci.menuItemId,
      titleSnap: menuItem.title,
      unitPrice: Number(ci.unitPriceSnapshot),
      quantity: Number(ci.quantity),
      lineTotal: Number(ci.lineTotal),
    };
  });

  const { error: orderItemsError } =
    await supabase
      .from("OrderItem")
      .insert(orderItems);

  if (orderItemsError) {
    console.error(
      "❌ ORDER ITEMS ERROR:",
      orderItemsError
    );

    throw {
      status: 500,
      message: "Failed to create order items",
    };
  }

  /*
   * The cart is NOT cleared here: card orders clear it only once the payment
   * succeeds (payment.service), so a customer who closes the payment page or
   * whose card is declined still has their cart.
   */
  if (input.paymentMethod === "cod") {
    await cartSvc.clearCart(cartRec.id);
    await recordOrderPromo({ ...order, userId });
  }

  await addStatusHistory(order.id, "pending");

  /*
   * Do not award loyalty points here.
   *
   * For card payments, points must be awarded only
   * after YooKassa confirms payment.status === "succeeded".
   *
   * For cash payments, points should be awarded only
   * after an authorized restaurant/admin action confirms
   * that the order was completed.
   */

  return {
    orderId: order.id,
    status: order.status,
    total: Number(order.total),
  };
}

/* ======================================================
   LIST ORDERS
====================================================== */

export async function listOrders(
  userId: number,
  opts: {
    status?: string;
    page?: number;
    limit?: number;
  }
) {
  const page = Math.max(1, Number(opts.page || 1));
  const limit = Math.min(50, Math.max(1, Number(opts.limit || 10)));
  const offset = (page - 1) * limit;

  let query = supabase
    .from("Order")
    // Items too, so the app's order list can show what was ordered.
    .select("*, OrderItem!OrderItem_orderId_fkey(*)")
    .eq("userId", userId)
    // Only orders that were actually paid. The payment flow writes "Paid";
    // older rows may have "paid". Cash orders ("unpaid") are real orders too.
    .or("paymentStatus.in.(Paid,paid),paymentMethod.eq.cod")
    .order("createdAt", {
      ascending: false,
    })
    .range(offset, offset + limit - 1);

  if (opts.status) {
    query = query.eq("status", opts.status);
  }

  const { data, error } = await query;

  if (error) {
    console.error("❌ LIST ORDERS ERROR:", error);

    throw {
      status: 500,
      message: "Failed to fetch orders",
    };
  }

  return data ?? [];
}

/* ======================================================
   GET ORDER DETAIL
====================================================== */

export async function getOrderDetail(
  userId: number,
  orderId: number
) {
  const { data: order, error } =
    await supabase
      .from("Order")
      .select("*")
      .eq("id", orderId)
      .eq("userId", userId)
      .single();

  if (error || !order) {
    throw {
      status: 404,
      message: "Order not found",
    };
  }

  const { data: items, error: itemsError } =
    await supabase
      .from("OrderItem")
      .select("*")
      .eq("orderId", orderId);

  if (itemsError) {
    console.error(
      "❌ ORDER ITEMS FETCH ERROR:",
      itemsError
    );
  }

  return {
    ...order,
    items: items ?? [],
  };
}

/* ======================================================
   COMPLETE ORDER
====================================================== */

export async function completeOrder(
  userId: number,
  orderId: number
) {
  const { data, error } =
    await supabase
      .from("Order")
      .update({
        status: "completed",
      })
      .eq("id", orderId)
      .eq("userId", userId)
      .select()
      .single();

  if (error || !data) {
    console.error(
      "❌ COMPLETE ORDER ERROR:",
      error
    );

    throw {
      status: 500,
      message: "Failed to complete order",
    };
  }

  await addStatusHistory(orderId, "completed");
  return data;
}