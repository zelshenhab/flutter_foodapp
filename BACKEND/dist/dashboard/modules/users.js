"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.usersRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.usersRouter = (0, express_1.Router)();
const ROLES = ["customer", "manager", "admin"];
const FIELDS = "id, email, name, avatarUrl, role, blocked, createdAt, lastActiveAt, loyaltyPoints, totalPointsEarned, totalPointsRedeemed";
exports.usersRouter.get("/", async (req, res) => {
    const page = Math.max(1, Number(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 25));
    let q = supabase_1.supabase.from("User").select(FIELDS, { count: "exact" }).order("createdAt", { ascending: false });
    const search = String(req.query.search ?? "").trim().replace(/[,()%_\\]/g, "");
    if (search) {
        q = /^\d+$/.test(search)
            ? q.or(`id.eq.${search},email.ilike.%${search}%`)
            : q.or(`email.ilike.%${search}%,name.ilike.%${search}%`);
    }
    if (req.query.role && ROLES.includes(String(req.query.role)))
        q = q.eq("role", String(req.query.role));
    if (req.query.blocked === "true")
        q = q.eq("blocked", true);
    const { data, error, count } = await q.range((page - 1) * limit, page * limit - 1);
    if (error)
        throw error;
    res.json({
        data,
        pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
    });
});
exports.usersRouter.get("/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const user = await (0, util_1.run)(supabase_1.supabase.from("User").select(FIELDS).eq("id", id).maybeSingle());
    if (!user)
        throw new errorHandler_1.HttpError(404, "User not found");
    const [orders, transactions] = await Promise.all([
        (0, util_1.run)(supabase_1.supabase.from("Order").select("id, status, total, paymentStatus, createdAt").eq("userId", id).order("createdAt", { ascending: false }).limit(20)),
        supabase_1.supabase.from("LoyaltyTransaction").select("*").eq("userId", id).order("createdAt", { ascending: false }).limit(20),
    ]);
    res.json({ data: { ...user, orders, transactions: transactions.data ?? [] } });
});
exports.usersRouter.patch("/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const admin = req.admin;
    const role = req.body?.role;
    if (role !== undefined && !ROLES.includes(role))
        throw new errorHandler_1.HttpError(400, "Unknown role");
    const blocked = (0, util_1.bool)(req.body?.blocked, "Blocked");
    if (id === admin?.id && (blocked === true || (role !== undefined && role === "customer"))) {
        throw new errorHandler_1.HttpError(400, "You can't block yourself or remove your own admin access");
    }
    const patch = (0, util_1.compact)({ name: (0, util_1.str)(req.body?.name, "Name", { max: 80 }), role, blocked });
    if (Object.keys(patch).length === 0)
        throw new errorHandler_1.HttpError(400, "Nothing to update");
    const data = await (0, util_1.run)(supabase_1.supabase.from("User").update(patch).eq("id", id).select(FIELDS).single(), "user");
    // A blocked user is signed out everywhere.
    if (blocked === true) {
        await supabase_1.supabase.from("RefreshToken").update({ revoked: true, revokedAt: new Date().toISOString() }).eq("userId", id).eq("revoked", false);
    }
    res.json({ data });
});
/** Add or remove bonus points (delta can be negative). */
exports.usersRouter.post("/:id/points", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const delta = (0, util_1.numField)(req.body?.delta, "Points", { required: true, int: true, min: -1000000, max: 1000000 });
    if (delta === 0)
        throw new errorHandler_1.HttpError(400, "Points must not be 0");
    const reason = (0, util_1.str)(req.body?.reason, "Reason", { max: 200 }) || "Adjusted by admin";
    const user = await (0, util_1.run)(supabase_1.supabase.from("User").select("loyaltyPoints, totalPointsEarned, totalPointsRedeemed").eq("id", id).maybeSingle());
    if (!user)
        throw new errorHandler_1.HttpError(404, "User not found");
    const current = Number(user.loyaltyPoints ?? 0);
    const next = Math.max(0, current + delta);
    const applied = next - current;
    const data = await (0, util_1.run)(supabase_1.supabase
        .from("User")
        .update({
        loyaltyPoints: next,
        ...(applied > 0 ? { totalPointsEarned: Number(user.totalPointsEarned ?? 0) + applied } : {}),
    })
        .eq("id", id)
        .select(FIELDS)
        .single());
    const { error: txError } = await supabase_1.supabase.from("LoyaltyTransaction").insert({
        userId: id,
        points: applied,
        type: "admin_adjustment",
        description: reason,
    });
    if (txError)
        console.error("Failed to record admin points adjustment:", txError);
    res.json({ data });
});
//# sourceMappingURL=users.js.map