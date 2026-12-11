"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.STORE_TZ = exports.DEFAULT_BRANCHES = exports.branchesRouter = void 0;
exports.branchOpenState = branchOpenState;
exports.assertBranchOpen = assertBranchOpen;
exports.listBranches = listBranches;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.branchesRouter = (0, express_1.Router)();
/** Used by the app until the Branch table exists (same as the old hard-coded list). */
exports.DEFAULT_BRANCHES = [
    { id: 0, code: "moskovsky", name: "Московский рынок", street: "ул. Шамиля Усманова 1", city: "Казань", phone: null, hours: null, isActive: true, position: 0 },
    { id: 0, code: "art_center", name: "ТЦ АРТ Центр", street: "ул. Николая Ершова 62", city: "Казань", phone: null, hours: null, isActive: true, position: 1 },
    { id: 0, code: "vesna_mall", name: "ТЦ Весна Молл", street: "ул. Азата Аббасова 4", city: "Казань", phone: null, hours: null, isActive: true, position: 2 },
];
/** The branches are in Kazan; opening hours are entered in local time. */
exports.STORE_TZ = "Europe/Moscow";
const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;
const toMin = (s) => Number(s.slice(0, 2)) * 60 + Number(s.slice(3, 5));
function localMinutes(d) {
    const parts = new Intl.DateTimeFormat("en-GB", { timeZone: exports.STORE_TZ, hour: "2-digit", minute: "2-digit", hourCycle: "h23" }).formatToParts(d);
    const get = (t) => Number(parts.find((p) => p.type === t)?.value ?? 0);
    return get("hour") * 60 + get("minute");
}
/**
 * Is the branch taking orders right now?
 * - closed by hand (closedUntil in the future) → closed;
 * - both times set → open between them (close earlier than open = past midnight;
 *   equal = round the clock);
 * - no hours set → always open (how it worked before hours existed).
 */
function branchOpenState(b, now = new Date()) {
    const open = HHMM.test(b?.openTime ?? "") ? b.openTime : null;
    const close = HHMM.test(b?.closeTime ?? "") ? b.closeTime : null;
    if (b?.closedUntil && new Date(b.closedUntil).getTime() > now.getTime()) {
        const untilReenabled = new Date(b.closedUntil).getUTCFullYear() >= 2100;
        return { openNow: false, opensAt: untilReenabled ? null : open, closesAt: null, closedManually: true };
    }
    if (!open || !close || open === close)
        return { openNow: true, opensAt: null, closesAt: null, closedManually: false };
    const n = localMinutes(now), o = toMin(open), c = toMin(close);
    const isOpen = o < c ? n >= o && n < c : n >= o || n < c;
    return { openNow: isOpen, opensAt: isOpen ? null : open, closesAt: isOpen ? close : null, closedManually: false };
}
/** Refuse an order for a closed branch. Unknown branch / read errors never block. */
async function assertBranchOpen(code) {
    const c = typeof code === "string" ? code.trim() : "";
    if (!c)
        return;
    const { data, error } = await supabase_1.supabase.from("Branch").select("*").eq("code", c).maybeSingle();
    if (error || !data)
        return;
    const s = branchOpenState(data);
    if (!s.openNow) {
        throw new errorHandler_1.HttpError(409, s.opensAt ? `Branch is closed until ${s.opensAt}` : "Branch is closed");
    }
}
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
        openTime: timeField(body?.openTime, "Opening time"),
        closeTime: timeField(body?.closeTime, "Closing time"),
        closedUntil: dateField(body?.closedUntil),
    });
}
/** 'HH:MM', or null/"" to clear; undefined = not sent. */
function timeField(v, label) {
    if (v === undefined)
        return undefined;
    if (v === null || v === "")
        return null;
    const s = String(v).trim();
    if (!HHMM.test(s))
        throw new errorHandler_1.HttpError(400, `${label} must look like 09:30`);
    return s;
}
function dateField(v) {
    if (v === undefined)
        return undefined;
    if (v === null || v === "")
        return null;
    const d = new Date(String(v));
    if (Number.isNaN(d.getTime()))
        throw new errorHandler_1.HttpError(400, "Closed until must be a date");
    return d.toISOString();
}
/** Before migration 004 the Branch table has no hours columns. */
function friendly(e) {
    const m = String(e?.message ?? "");
    if (e?.status === 503 || /openTime|closeTime|closedUntil/.test(m)) {
        throw new errorHandler_1.HttpError(503, "Run BACKEND/supabase/migrations/004_branch_hours.sql in Supabase → SQL editor to use opening hours.");
    }
    throw e;
}
exports.branchesRouter.get("/", async (_req, res) => {
    const rows = await listBranches(false);
    res.json({ data: rows.map((b) => ({ ...b, ...branchOpenState(b) })) });
});
exports.branchesRouter.post("/", async (req, res) => {
    const f = fields(req.body, true);
    const code = (0, util_1.str)(req.body?.code, "Code", { max: 60 }) || (0, util_1.slugify)(f.name).replace(/-/g, "_");
    const data = await (0, util_1.run)(supabase_1.supabase.from("Branch").insert({ city: "Казань", isActive: true, ...f, code }).select().single(), "branch").catch(friendly);
    res.status(201).json({ data });
});
exports.branchesRouter.patch("/:id", async (req, res) => {
    const data = await (0, util_1.run)(supabase_1.supabase.from("Branch").update(fields(req.body, false)).eq("id", (0, util_1.idParam)(req)).select().single(), "branch").catch(friendly);
    res.json({ data });
});
exports.branchesRouter.delete("/:id", async (req, res) => {
    await (0, util_1.run)(supabase_1.supabase.from("Branch").delete().eq("id", (0, util_1.idParam)(req)), "branch");
    res.json({ ok: true });
});
//# sourceMappingURL=branches.js.map