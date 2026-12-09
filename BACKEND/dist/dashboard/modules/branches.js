"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.DEFAULT_BRANCHES = exports.branchesRouter = void 0;
exports.listBranches = listBranches;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const util_1 = require("../util");
exports.branchesRouter = (0, express_1.Router)();
/** Used by the app until the Branch table exists (same as the old hard-coded list). */
exports.DEFAULT_BRANCHES = [
    { id: 0, code: "moskovsky", name: "Московский рынок", street: "ул. Шамиля Усманова 1", city: "Казань", phone: null, hours: null, isActive: true, position: 0 },
    { id: 0, code: "art_center", name: "ТЦ АРТ Центр", street: "ул. Николая Ершова 62", city: "Казань", phone: null, hours: null, isActive: true, position: 1 },
    { id: 0, code: "vesna_mall", name: "ТЦ Весна Молл", street: "ул. Азата Аббасова 4", city: "Казань", phone: null, hours: null, isActive: true, position: 2 },
];
async function listBranches(activeOnly) {
    let q = supabase_1.supabase.from("Branch").select("*").order("position").order("id");
    if (activeOnly)
        q = q.eq("isActive", true);
    const { data, error } = await q;
    if (error) {
        if ((0, util_1.isMissingTable)(error))
            return activeOnly ? exports.DEFAULT_BRANCHES : [];
        throw error;
    }
    return data ?? [];
}
function fields(body, creating) {
    return (0, util_1.compact)({
        name: (0, util_1.str)(body?.name, "Name", { required: creating, max: 120 }) ?? undefined,
        street: (0, util_1.str)(body?.street, "Street", { required: creating, max: 200 }) ?? undefined,
        city: (0, util_1.str)(body?.city, "City", { max: 80 }),
        phone: (0, util_1.str)(body?.phone, "Phone", { max: 40 }),
        hours: (0, util_1.str)(body?.hours, "Hours", { max: 120 }),
        isActive: (0, util_1.bool)(body?.isActive, "Active"),
        position: (0, util_1.numField)(body?.position, "Position", { int: true }) ?? undefined,
    });
}
exports.branchesRouter.get("/", async (_req, res) => {
    res.json({ data: await listBranches(false) });
});
exports.branchesRouter.post("/", async (req, res) => {
    const f = fields(req.body, true);
    const code = (0, util_1.str)(req.body?.code, "Code", { max: 60 }) || (0, util_1.slugify)(f.name).replace(/-/g, "_");
    const data = await (0, util_1.run)(supabase_1.supabase.from("Branch").insert({ city: "Казань", isActive: true, ...f, code }).select().single(), "branch");
    res.status(201).json({ data });
});
exports.branchesRouter.patch("/:id", async (req, res) => {
    const data = await (0, util_1.run)(supabase_1.supabase.from("Branch").update(fields(req.body, false)).eq("id", (0, util_1.idParam)(req)).select().single(), "branch");
    res.json({ data });
});
exports.branchesRouter.delete("/:id", async (req, res) => {
    await (0, util_1.run)(supabase_1.supabase.from("Branch").delete().eq("id", (0, util_1.idParam)(req)), "branch");
    res.json({ ok: true });
});
//# sourceMappingURL=branches.js.map