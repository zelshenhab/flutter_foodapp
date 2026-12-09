"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.menuRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.menuRouter = (0, express_1.Router)();
async function uniqueSlug(table, title, exceptId) {
    const base = (0, util_1.slugify)(title);
    const rows = await (0, util_1.run)(supabase_1.supabase.from(table).select("id, slug").ilike("slug", `${base}%`));
    const taken = new Set(rows.filter((r) => r.id !== exceptId).map((r) => r.slug));
    if (!taken.has(base))
        return base;
    let i = 2;
    while (taken.has(`${base}-${i}`))
        i++;
    return `${base}-${i}`;
}
/* ---------------- CATEGORIES ---------------- */
exports.menuRouter.get("/categories", async (_req, res) => {
    const cats = await (0, util_1.run)(supabase_1.supabase.from("Category").select("*").order("position").order("id"));
    const items = await (0, util_1.run)(supabase_1.supabase.from("MenuItem").select("categoryId, isActive"));
    const counts = new Map();
    for (const it of items) {
        const c = counts.get(it.categoryId) ?? { total: 0, active: 0 };
        c.total++;
        if (it.isActive)
            c.active++;
        counts.set(it.categoryId, c);
    }
    res.json({
        data: cats.map((c) => ({ ...c, itemCount: counts.get(c.id)?.total ?? 0, activeCount: counts.get(c.id)?.active ?? 0 })),
    });
});
exports.menuRouter.post("/categories", async (req, res) => {
    const title = (0, util_1.str)(req.body?.title, "Title", { required: true, max: 80 });
    const last = await (0, util_1.run)(supabase_1.supabase.from("Category").select("position").order("position", { ascending: false }).limit(1));
    const position = (0, util_1.numField)(req.body?.position, "Position", { int: true }) ?? (Number(last[0]?.position ?? -1) + 1);
    const data = await (0, util_1.run)(supabase_1.supabase.from("Category").insert({ title, slug: await uniqueSlug("Category", title), position }).select().single(), "category");
    res.status(201).json({ data });
});
// Must be before /categories/:id
exports.menuRouter.put("/categories/reorder", async (req, res) => {
    const ids = req.body?.ids;
    if (!Array.isArray(ids) || ids.some((x) => !Number.isInteger(x)))
        throw new errorHandler_1.HttpError(400, "ids must be a list of category ids");
    await Promise.all(ids.map((id, position) => (0, util_1.run)(supabase_1.supabase.from("Category").update({ position }).eq("id", id))));
    res.json({ ok: true });
});
exports.menuRouter.patch("/categories/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    // Slug stays stable: the app uses it as the category id.
    const patch = (0, util_1.compact)({
        title: (0, util_1.str)(req.body?.title, "Title", { max: 80 }) ?? undefined,
        position: (0, util_1.numField)(req.body?.position, "Position", { int: true }) ?? undefined,
    });
    const data = await (0, util_1.run)(supabase_1.supabase.from("Category").update(patch).eq("id", id).select().single(), "category");
    res.json({ data });
});
exports.menuRouter.delete("/categories/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const { count } = await supabase_1.supabase.from("MenuItem").select("id", { count: "exact", head: true }).eq("categoryId", id);
    if ((count ?? 0) > 0) {
        throw new errorHandler_1.HttpError(409, `This category still has ${count} item(s). Move or delete them first.`);
    }
    await (0, util_1.run)(supabase_1.supabase.from("Category").delete().eq("id", id), "category");
    res.json({ ok: true });
});
/* ---------------- ITEMS ---------------- */
/** null = available again; ISO date = sold out until then (the dashboard sends end of today). */
function soldOutField(v) {
    if (v === undefined)
        return undefined;
    if (v === null || v === "")
        return null;
    const t = new Date(String(v));
    if (Number.isNaN(t.getTime()))
        throw new errorHandler_1.HttpError(400, "Invalid sold-out time");
    return t.toISOString();
}
function itemFields(body, creating) {
    return (0, util_1.compact)({
        categoryId: (0, util_1.numField)(body?.categoryId, "Category", { required: creating, int: true }) ?? undefined,
        title: (0, util_1.str)(body?.title, "Title", { required: creating, max: 120 }) ?? undefined,
        description: (0, util_1.str)(body?.description, "Description", { max: 2000 }),
        imageUrl: (0, util_1.str)(body?.imageUrl, "Image", { max: 1000 }),
        basePrice: (0, util_1.numField)(body?.basePrice, "Price", { required: creating, min: 0, max: 1000000 }) ?? undefined,
        isActive: (0, util_1.bool)(body?.isActive, "Active"),
        isPopular: (0, util_1.bool)(body?.isPopular, "Popular"),
        iikoProductId: (0, util_1.str)(body?.iikoProductId, "iiko product id", { max: 100 }),
        soldOutUntil: soldOutField(body?.soldOutUntil),
    });
}
exports.menuRouter.get("/items", async (req, res) => {
    let q = supabase_1.supabase.from("MenuItem").select("*").order("isPopular", { ascending: false }).order("title");
    if (req.query.categoryId)
        q = q.eq("categoryId", Number(req.query.categoryId));
    if (req.query.active === "true")
        q = q.eq("isActive", true);
    if (req.query.active === "false")
        q = q.eq("isActive", false);
    const search = String(req.query.search ?? "").trim();
    if (search)
        q = q.ilike("title", `%${search.replace(/[\\%_]/g, "\\$&")}%`);
    res.json({ data: await (0, util_1.run)(q) });
});
exports.menuRouter.post("/items", async (req, res) => {
    const fields = itemFields(req.body, true);
    const data = await (0, util_1.run)(supabase_1.supabase
        .from("MenuItem")
        .insert({ isActive: true, isPopular: false, ...fields, slug: await uniqueSlug("MenuItem", fields.title) })
        .select()
        .single(), "item");
    res.status(201).json({ data });
});
exports.menuRouter.patch("/items/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const data = await (0, util_1.run)(supabase_1.supabase.from("MenuItem").update(itemFields(req.body, false)).eq("id", id).select().single(), "item");
    res.json({ data });
});
exports.menuRouter.delete("/items/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    await (0, util_1.run)(supabase_1.supabase.from("MenuItem").delete().eq("id", id), "item");
    res.json({ ok: true });
});
//# sourceMappingURL=menu.js.map