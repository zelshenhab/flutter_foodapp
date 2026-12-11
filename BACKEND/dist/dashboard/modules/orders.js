"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.REAL_ORDER = exports.PAYMENT_STATUSES = exports.ORDER_STATUSES = exports.ordersRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const loyalty_service_1 = require("../../mobile_application/modules/loyalty/loyalty.service");
const util_1 = require("../util");
/** Cancelled or refunded orders give back their points effect. */
async function maybeReverseLoyalty(id, status, paymentStatus) {
    const cancelled = status === "cancelled" || paymentStatus === "Cancelled" || paymentStatus === "Refunded";
    if (!cancelled)
        return undefined;
    try {
        return await (0, loyalty_service_1.reverseOrderLoyalty)(id);
    }
    catch (err) {
        // The order change itself is already saved; don't fail the request.
        console.error(`Failed to reverse loyalty for order ${id}:`, err);
        return undefined;
    }
}
exports.ordersRouter = (0, express_1.Router)();
exports.ORDER_STATUSES = ["pending", "preparing", "ready", "completed", "cancelled"];
// Same spelling the payment flow writes (payment.service: "Pending" / "Paid" / "Cancelled").
exports.PAYMENT_STATUSES = ["Pending", "Paid", "Cancelled", "Failed", "Refunded"];
/**
 * A "real" order: paid by card, or cash on delivery. Card orders whose payment
 * page was opened but never completed stay "Pending" and are hidden unless
 * the dashboard asks for them (?unpaid=1), so the kitchen never prepares them.
 */
exports.REAL_ORDER = "paymentStatus.in.(Paid,paid,Refunded),paymentMethod.eq.cod";
const PAID_OR_CASH = "paymentStatus.in.(Paid,paid),paymentMethod.eq.cod";
const SELECT = `
  *,
  User(id, email, name, avatarUrl),
  OrderItem!OrderItem_orderId_fkey(id, menuItemId, titleSnap, optionsSnap, unitPrice, quantity, lineTotal)
`;
exports.ordersRouter.get("/", async (req, res) => {
    const page = Math.max(1, Number(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 25));
    let q = supabase_1.supabase.from("Order").select(SELECT, { count: "exact" }).order("createdAt", { ascending: false });
    const status = String(req.query.status ?? "");
    if (status === "active")
        q = q.in("status", ["pending", "preparing", "ready"]);
    else if (exports.ORDER_STATUSES.includes(status))
        q = q.eq("status", status);
    if (req.query.from)
        q = q.gte("createdAt", String(req.query.from));
    if (req.query.to)
        q = q.lte("createdAt", String(req.query.to));
    const search = String(req.query.search ?? "").trim().replace(/^#/, "");
    if (search) {
        if (/^\d+$/.test(search))
            q = q.eq("id", Number(search));
        else {
            const users = await (0, util_1.run)(supabase_1.supabase
                .from("User")
                .select("id")
                .or(`email.ilike.%${search.replace(/[,()%_\\]/g, "")}%,name.ilike.%${search.replace(/[,()%_\\]/g, "")}%`)
                .limit(200));
            q = q.in("userId", users.length ? users.map((u) => u.id) : [-1]);
        }
    }
    // Looking up an order by its number always finds it, paid or not.
    const byNumber = /^\d+$/.test(search);
    if (req.query.unpaid === "1") {
        if (!byNumber)
            q = q.not("paymentStatus", "in", "(Paid,paid,Refunded)").neq("paymentMethod", "cod");
    }
    else if (!byNumber) {
        q = q.or(status === "active" ? PAID_OR_CASH : exports.REAL_ORDER);
    }
    q = q.range((page - 1) * limit, page * limit - 1);
    const { data, error, count } = await q;
    if (error)
        throw error;
    // Count of orders the kitchen still has to handle — shown as a badge.
    const { count: activeCount } = await supabase_1.supabase
        .from("Order")
        .select("id", { count: "exact", head: true })
        .in("status", ["pending", "preparing", "ready"])
        .or(PAID_OR_CASH);
    const { count: unpaidCount } = await supabase_1.supabase
        .from("Order")
        .select("id", { count: "exact", head: true })
        .not("paymentStatus", "in", "(Paid,paid,Refunded)")
        .neq("paymentMethod", "cod");
    res.json({
        data,
        activeCount: activeCount ?? 0,
        unpaidCount: unpaidCount ?? 0,
        pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
    });
});
exports.ordersRouter.get("/:id", async (req, res) => {
    const data = await (0, util_1.run)(supabase_1.supabase.from("Order").select(SELECT).eq("id", (0, util_1.idParam)(req)).maybeSingle());
    if (!data)
        throw new errorHandler_1.HttpError(404, "Order not found");
    res.json({ data });
});
exports.ordersRouter.patch("/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const { status, paymentStatus } = req.body || {};
    if (status !== undefined && !exports.ORDER_STATUSES.includes(status))
        throw new errorHandler_1.HttpError(400, "Unknown order status");
    if (paymentStatus !== undefined && !exports.PAYMENT_STATUSES.includes(paymentStatus))
        throw new errorHandler_1.HttpError(400, "Unknown payment status");
    const patch = (0, util_1.compact)({ status, paymentStatus, notes: (0, util_1.str)(req.body?.notes, "Notes", { max: 1000 }) });
    if (Object.keys(patch).length === 0)
        throw new errorHandler_1.HttpError(400, "Nothing to update");
    const data = await (0, util_1.run)(supabase_1.supabase.from("Order").update(patch).eq("id", id).select(SELECT).single(), "order");
    const loyalty = await maybeReverseLoyalty(id, status, paymentStatus);
    res.json({ data, loyalty });
});
// Backwards compatible with the old dashboard.
exports.ordersRouter.put("/:id/status", async (req, res) => {
    const status = req.body?.status;
    if (!exports.ORDER_STATUSES.includes(status))
        throw new errorHandler_1.HttpError(400, "Unknown order status");
    const id = (0, util_1.idParam)(req);
    const data = await (0, util_1.run)(supabase_1.supabase.from("Order").update({ status }).eq("id", id).select().single(), "order");
    await maybeReverseLoyalty(id, status);
    res.json({ data });
});
//# sourceMappingURL=orders.js.map