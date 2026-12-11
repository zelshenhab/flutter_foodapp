"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.analyticsRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
exports.analyticsRouter = (0, express_1.Router)();
/** PostgREST returns at most 1000 rows per request — page through everything. */
async function fetchAll(build) {
    const out = [];
    const size = 1000;
    for (let page = 0; page < 50; page++) {
        const { data, error } = await build(page * size, page * size + size - 1);
        if (error)
            throw error;
        out.push(...(data ?? []));
        if (!data || data.length < size)
            break;
    }
    return out;
}
const STATUSES = ["pending", "preparing", "ready", "completed", "cancelled"];
exports.analyticsRouter.get("/overview", async (req, res) => {
    const from = req.query.from ? String(req.query.from) : "1970-01-01T00:00:00Z";
    const to = req.query.to ? String(req.query.to) : new Date().toISOString();
    // Client's UTC offset in minutes (JS getTimezoneOffset, e.g. -180 for Kazan).
    const tz = Number(req.query.tz) || 0;
    const orders = await fetchAll((a, b) => supabase_1.supabase
        .from("Order")
        .select("id, createdAt, total, status, userId, paymentMethod, paymentStatus, discount")
        .gte("createdAt", from)
        .lte("createdAt", to)
        .order("id")
        .range(a, b));
    // Revenue counts only money that came in: card orders that were paid, and
    // cash orders. Unfinished card checkouts are not sales.
    const isReal = (o) => o.paymentStatus === "Paid" || o.paymentStatus === "paid" || o.paymentMethod === "cod";
    const valid = orders.filter((o) => o.status !== "cancelled" && isReal(o));
    const revenue = valid.reduce((s, o) => s + Number(o.total || 0), 0);
    const discounts = valid.reduce((s, o) => s + Number(o.discount || 0), 0);
    const byStatus = Object.fromEntries(STATUSES.map((s) => [s, 0]));
    for (const o of orders)
        if (isReal(o) && o.status in byStatus)
            byStatus[o.status]++;
    const byPayment = {};
    for (const o of valid) {
        const k = o.paymentMethod || "other";
        byPayment[k] ?? (byPayment[k] = { count: 0, total: 0 });
        byPayment[k].count++;
        byPayment[k].total += Number(o.total || 0);
    }
    // Revenue per local day (or per hour when the range is ~1 day).
    const spanH = (new Date(to).getTime() - new Date(from).getTime()) / 36e5;
    const hourly = spanH <= 26;
    const series = new Map();
    for (const o of valid) {
        const local = new Date(new Date(o.createdAt).getTime() - tz * 60000).toISOString();
        const key = hourly ? local.slice(0, 13) + ":00" : local.slice(0, 10);
        const e = series.get(key) ?? { revenue: 0, orders: 0 };
        e.revenue += Number(o.total || 0);
        e.orders++;
        series.set(key, e);
    }
    // Top items (only from non-cancelled orders in range).
    const ids = valid.map((o) => o.id);
    const itemsMap = new Map();
    for (let i = 0; i < ids.length; i += 300) {
        const chunk = ids.slice(i, i + 300);
        const rows = await fetchAll((a, b) => supabase_1.supabase.from("OrderItem").select("menuItemId, titleSnap, quantity, lineTotal").in("orderId", chunk).range(a, b));
        for (const r of rows) {
            const e = itemsMap.get(r.menuItemId) ?? { title: r.titleSnap, qty: 0, total: 0 };
            e.qty += Number(r.quantity || 0);
            e.total += Number(r.lineTotal || 0);
            itemsMap.set(r.menuItemId, e);
        }
    }
    const { count: newUsers } = await supabase_1.supabase
        .from("User")
        .select("id", { count: "exact", head: true })
        .gte("createdAt", from)
        .lte("createdAt", to);
    res.json({
        data: {
            revenue,
            discounts,
            orders: orders.filter(isReal).length,
            validOrders: valid.length,
            avgOrder: valid.length ? revenue / valid.length : 0,
            customers: new Set(valid.map((o) => o.userId)).size,
            newUsers: newUsers ?? 0,
            byStatus,
            byPayment,
            hourly,
            series: [...series].map(([date, v]) => ({ date, ...v })).sort((a, b) => a.date.localeCompare(b.date)),
            topItems: [...itemsMap]
                .map(([menuItemId, v]) => ({ menuItemId, ...v }))
                .sort((a, b) => b.qty - a.qty)
                .slice(0, 10),
        },
    });
});
//# sourceMappingURL=analytics.js.map