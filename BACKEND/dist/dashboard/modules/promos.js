"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.promosRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.promosRouter = (0, express_1.Router)();
function fields(body, creating) {
    const type = body?.type;
    if ((creating || type !== undefined) && !["percent", "fixed"].includes(type)) {
        throw new errorHandler_1.HttpError(400, "Type must be percent or fixed");
    }
    const value = (0, util_1.numField)(body?.value, "Value", { required: creating, min: 0.01, max: 1000000 });
    if (type === "percent" && value != null && value > 100)
        throw new errorHandler_1.HttpError(400, "Percent can't be more than 100");
    const code = (0, util_1.str)(body?.code, "Code", { required: creating, max: 40 });
    const out = (0, util_1.compact)({
        code: code ? code.toUpperCase().replace(/\s+/g, "") : code ?? undefined,
        title: (0, util_1.str)(body?.title, "Title", { required: creating, max: 120 }) ?? undefined,
        description: (0, util_1.str)(body?.description, "Description", { max: 1000 }),
        type,
        value: value ?? undefined,
        validFrom: (0, util_1.str)(body?.validFrom, "Valid from"),
        validTo: (0, util_1.str)(body?.validTo, "Valid to"),
        minSubtotal: (0, util_1.numField)(body?.minSubtotal, "Minimum order", { min: 0 }),
        active: (0, util_1.bool)(body?.active, "Active"),
    });
    if (out.validFrom && out.validTo && new Date(out.validFrom) > new Date(out.validTo)) {
        throw new errorHandler_1.HttpError(400, "Start date is after end date");
    }
    return out;
}
exports.promosRouter.get("/", async (_req, res) => {
    const promos = await (0, util_1.run)(supabase_1.supabase.from("Promo").select("*").order("id", { ascending: false }));
    const usage = await supabase_1.supabase.from("PromoUsage").select("promoId");
    const counts = new Map();
    for (const u of usage.data ?? [])
        counts.set(u.promoId, (counts.get(u.promoId) ?? 0) + 1);
    res.json({ data: promos.map((p) => ({ ...p, usedCount: counts.get(p.id) ?? 0 })) });
});
exports.promosRouter.post("/", async (req, res) => {
    const data = await (0, util_1.run)(supabase_1.supabase.from("Promo").insert({ active: true, ...fields(req.body, true) }).select().single(), "promo code");
    res.status(201).json({ data });
});
exports.promosRouter.patch("/:id", async (req, res) => {
    const data = await (0, util_1.run)(supabase_1.supabase.from("Promo").update(fields(req.body, false)).eq("id", (0, util_1.idParam)(req)).select().single(), "promo code");
    res.json({ data });
});
exports.promosRouter.delete("/:id", async (req, res) => {
    await (0, util_1.run)(supabase_1.supabase.from("Promo").delete().eq("id", (0, util_1.idParam)(req)), "promo code");
    res.json({ ok: true });
});
//# sourceMappingURL=promos.js.map