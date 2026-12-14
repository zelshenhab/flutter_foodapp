import { supabase } from "../../../core/config/supabase";

export async function fetchPromos() {
  const now = new Date().toISOString();

  console.log("Fetching promos at:", now);

  const { data, error } = await supabase
    .from("Promo")
    .select("*")
    .eq("active", true)
    .or(`"validFrom".is.null,"validFrom".lte.${now}`)  // Use quotes for column names
    .or(`"validTo".is.null,"validTo".gte.${now}`)      // validTo is null OR >= now
    .order("id", { ascending: false });

  if (error) {
    console.error("Error fetching promos:", error);
    throw { status: 500, message: "Failed to fetch promos", details: error.message };
  }

  console.log(`Found ${data?.length || 0} active promos`);
  
  // Log each promo for debugging
  data?.forEach(promo => {
    console.log(`Promo: ${promo.code}, validFrom: ${promo.validFrom}, validTo: ${promo.validTo}`);
  });

  return data ?? [];
}

export async function validatePromo(code: string, subtotal: number, userId?: number) {
  const now = new Date().toISOString();
  
  // Get promo with all details
  const { data: promo, error } = await supabase
    .from("Promo")
    .select("*")
    .eq("code", code.toUpperCase())
    .eq("active", true)
    .single();

  if (error || !promo) {
    throw { status: 400, message: "Промокод не найден" };
  }

  // Check date range
  if (promo.validFrom && new Date(promo.validFrom) > new Date(now)) {
    throw { status: 400, message: "Промокод еще не активен" };
  }
  
  if (promo.validTo && new Date(promo.validTo) < new Date(now)) {
    throw { status: 400, message: "Срок действия промокода истек" };
  }

  // Check minimum subtotal
  const minSubtotal = Number(promo.minSubtotal || 0);
  if (minSubtotal > 0 && subtotal < minSubtotal) {
    throw { status: 400, message: `Минимальная сумма заказа для этого промокода: ${minSubtotal} ₽` };
  }

  // Check usage limit
  if (promo.usageLimit && promo.usageLimit > 0) {
    const { count } = await supabase
      .from("PromoUsage")
      .select("*", { count: 'exact', head: true })
      .eq("promoId", promo.id);

    if (count && count >= promo.usageLimit) {
      throw { status: 400, message: "Промокод достиг лимита использований" };
    }
  }

  if (userId) {
    // Once per customer. (limit(1): with several rows maybeSingle() errors
    // and the check used to let the code through.)
    const { data: used } = await supabase
      .from("PromoUsage")
      .select("id")
      .eq("promoId", promo.id)
      .eq("userId", userId)
      .limit(1);

    if (used && used.length > 0) {
      throw { status: 400, message: "Вы уже использовали этот промокод" };
    }

    // "First order only": the customer has no paid (or cash) order yet.
    if (promo.firstOrderOnly === true) {
      const { count } = await supabase
        .from("Order")
        .select("id", { count: "exact", head: true })
        .eq("userId", userId)
        .neq("status", "cancelled")
        .or("paymentStatus.in.(Paid,paid),paymentMethod.eq.cod");
      if ((count ?? 0) > 0) {
        throw { status: 400, message: "Промокод действует только на первый заказ" };
      }
    }
  }

  // Calculate discount
  let discountAmount = 0;
  const type = promo.type;
  const value = Number(promo.value);

  if (type === "percent") {
    discountAmount = (value / 100) * subtotal;
  } else if (type === "fixed") {
    discountAmount = Math.min(value, subtotal);
  }

  discountAmount = Math.round(discountAmount * 100) / 100;

  return {
    promo,
    discountAmount,
    isValid: true
  };
}

/**
 * Counts a promo code as used by this order (once per order). Called when an
 * order becomes real: card payment confirmed, or a cash order is placed.
 * Never throws — a counting problem must not break a paid order.
 */
export async function recordOrderPromo(order: {
  id: number;
  userId: number;
  promoCode?: string | null;
  subtotal?: number | string | null;
}) {
  try {
    const code = String(order.promoCode ?? "").trim().toUpperCase();
    if (!code) return;
    const { data: promo } = await supabase.from("Promo").select("id, type, value").eq("code", code).maybeSingle();
    if (!promo) return;

    const { data: existing } = await supabase
      .from("PromoUsage")
      .select("id")
      .eq("promoId", promo.id)
      .eq("orderId", order.id)
      .limit(1);
    if (existing && existing.length > 0) return;

    const subtotal = Number(order.subtotal ?? 0);
    const value = Number(promo.value ?? 0);
    const discountAmount =
      promo.type === "percent"
        ? Math.round((value / 100) * subtotal * 100) / 100
        : Math.min(value, subtotal);

    const { error } = await supabase.from("PromoUsage").insert({
      promoId: promo.id,
      userId: order.userId,
      orderId: order.id,
      discountAmount,
      usedAt: new Date().toISOString(),
    });
    if (error && error.code !== "23505") console.error("Failed to record promo usage:", error);
  } catch (err) {
    console.error("Failed to record promo usage:", err);
  }
}
