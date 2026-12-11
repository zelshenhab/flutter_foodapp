"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.preview = preview;
exports.createOrder = createOrder;
exports.listOrders = listOrders;
exports.getOrderDetail = getOrderDetail;
exports.completeOrder = completeOrder;
const supabase_1 = require("../../../core/config/supabase");
const cartSvc = __importStar(require("../cart/cart.service"));
const menu_service_1 = require("../menu/menu.service");
const branches_1 = require("../../../dashboard/modules/branches");
/* ======================================================
   HELPERS
====================================================== */
function getMenuItem(ci) {
    if (!ci.MenuItem || typeof ci.MenuItem !== "object") {
        throw {
            status: 400,
            message: "One or more items are no longer available",
        };
    }
    return ci.MenuItem;
}
function round2(value) {
    return Math.round(value * 100) / 100;
}
/* ======================================================
   PREVIEW
====================================================== */
async function preview(userId) {
    return cartSvc.getCart(userId);
}
/* ======================================================
   CREATE ORDER
====================================================== */
async function createOrder(userId, input) {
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
    await (0, branches_1.assertBranchOpen)(input.address?.branchId);
    // Something may have been marked "sold out" after it went into the cart.
    await (0, menu_service_1.assertOrderable)(cart.items.map((it) => Number(it.menuItemId)));
    const subtotal = Number(cart.subtotal);
    const promoDiscount = Number(cart.discount);
    const pointsDiscount = Number(cart.pointsDiscount);
    const deliveryFee = Number(cart.deliveryFee);
    const totalDiscount = round2(promoDiscount + pointsDiscount);
    const finalTotal = round2(Math.max(0, subtotal - totalDiscount + deliveryFee));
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
    const { data: order, error: orderError } = await supabase_1.supabase
        .from("Order")
        .insert({
        userId,
        status: "pending",
        paymentMethod: input.paymentMethod,
        paymentStatus: input.paymentMethod === "cod"
            ? "unpaid"
            : "pending",
        subtotal,
        discount: totalDiscount,
        deliveryFee,
        total: finalTotal,
        pointsUsed: Number(cart.appliedPoints ?? 0),
        addressSnapshot: input.address ?? { text: "N/A" },
        promoCode: cart.promoCode ?? null,
        notes: input.notes ?? null,
    })
        .select()
        .single();
    if (orderError || !order) {
        console.error("❌ ORDER INSERT ERROR:", orderError);
        throw {
            status: 500,
            message: "Failed to create order",
        };
    }
    /* -----------------------------------------
     * 3. LOAD CART ITEMS
     * --------------------------------------- */
    const { data: cartItems, error: cartItemsError, } = await supabase_1.supabase
        .from("CartItem")
        .select(`
      id,
      menuItemId,
      quantity,
      unitPriceSnapshot,
      lineTotal,
      MenuItem (
        id,
        title
      )
    `)
        .eq("cartId", cartRec.id)
        .order("id", { ascending: true });
    if (cartItemsError || !cartItems?.length) {
        console.error("❌ CART ITEMS ERROR:", cartItemsError);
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
    const { error: orderItemsError } = await supabase_1.supabase
        .from("OrderItem")
        .insert(orderItems);
    if (orderItemsError) {
        console.error("❌ ORDER ITEMS ERROR:", orderItemsError);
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
    }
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
async function listOrders(userId, opts) {
    const page = Math.max(1, Number(opts.page || 1));
    const limit = Math.min(50, Math.max(1, Number(opts.limit || 10)));
    const offset = (page - 1) * limit;
    let query = supabase_1.supabase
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
async function getOrderDetail(userId, orderId) {
    const { data: order, error } = await supabase_1.supabase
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
    const { data: items, error: itemsError } = await supabase_1.supabase
        .from("OrderItem")
        .select("*")
        .eq("orderId", orderId);
    if (itemsError) {
        console.error("❌ ORDER ITEMS FETCH ERROR:", itemsError);
    }
    return {
        ...order,
        items: items ?? [],
    };
}
/* ======================================================
   COMPLETE ORDER
====================================================== */
async function completeOrder(userId, orderId) {
    const { data, error } = await supabase_1.supabase
        .from("Order")
        .update({
        status: "completed",
    })
        .eq("id", orderId)
        .eq("userId", userId)
        .select()
        .single();
    if (error || !data) {
        console.error("❌ COMPLETE ORDER ERROR:", error);
        throw {
            status: 500,
            message: "Failed to complete order",
        };
    }
    return data;
}
//# sourceMappingURL=order.service.js.map