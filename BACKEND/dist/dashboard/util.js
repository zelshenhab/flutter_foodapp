"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.dbError = dbError;
exports.isMissingTable = isMissingTable;
exports.run = run;
exports.idParam = idParam;
exports.str = str;
exports.numField = numField;
exports.bool = bool;
exports.compact = compact;
exports.slugify = slugify;
const errorHandler_1 = require("../core/middlewares/errorHandler");
/** Postgres / PostgREST error → HttpError with a message the dashboard can show. */
function dbError(err, what = "record") {
    const code = err?.code;
    if (code === "23503") {
        throw new errorHandler_1.HttpError(409, `This ${what} is used elsewhere (orders, carts…) and can't be deleted. Disable it instead.`);
    }
    if (code === "23505")
        throw new errorHandler_1.HttpError(409, `A ${what} with the same value already exists.`);
    if (code === "22P02" || code === "23502" || code === "23514") {
        throw new errorHandler_1.HttpError(400, err?.message || "Invalid value");
    }
    if (isMissingTable(err)) {
        throw new errorHandler_1.HttpError(503, "Database table/column is missing. Run BACKEND/supabase/migrations/001_admin_dashboard.sql in Supabase → SQL editor.");
    }
    throw err;
}
function isMissingTable(err) {
    const msg = String(err?.message ?? "");
    return (err?.code === "42P01" ||
        err?.code === "PGRST205" ||
        err?.code === "PGRST204" || // unknown column
        err?.code === "42703" ||
        /does not exist|could not find the/i.test(msg));
}
/** Runs a Supabase query and returns data, mapping errors. */
async function run(q, what) {
    const { data, error } = await q;
    if (error)
        dbError(error, what);
    return data;
}
function idParam(req, name = "id") {
    const id = Number(req.params[name]);
    if (!Number.isInteger(id) || id <= 0)
        throw new errorHandler_1.HttpError(400, `Invalid ${name}`);
    return id;
}
function str(v, field, opts = {}) {
    if (v === undefined || v === null || (typeof v === "string" && v.trim() === "")) {
        if (opts.required)
            throw new errorHandler_1.HttpError(400, `${field} is required`);
        return v === undefined ? undefined : null;
    }
    if (typeof v !== "string")
        throw new errorHandler_1.HttpError(400, `${field} must be text`);
    const s = v.trim();
    if (opts.max && s.length > opts.max)
        throw new errorHandler_1.HttpError(400, `${field} is too long`);
    return s;
}
function numField(v, field, opts = {}) {
    if (v === undefined || v === null || v === "") {
        if (opts.required)
            throw new errorHandler_1.HttpError(400, `${field} is required`);
        return v === undefined ? undefined : null;
    }
    const n = Number(v);
    if (!Number.isFinite(n))
        throw new errorHandler_1.HttpError(400, `${field} must be a number`);
    if (opts.int && !Number.isInteger(n))
        throw new errorHandler_1.HttpError(400, `${field} must be a whole number`);
    if (opts.min !== undefined && n < opts.min)
        throw new errorHandler_1.HttpError(400, `${field} must be ≥ ${opts.min}`);
    if (opts.max !== undefined && n > opts.max)
        throw new errorHandler_1.HttpError(400, `${field} must be ≤ ${opts.max}`);
    return n;
}
function bool(v, field) {
    if (v === undefined)
        return undefined;
    if (typeof v !== "boolean")
        throw new errorHandler_1.HttpError(400, `${field} must be true/false`);
    return v;
}
/** Drops undefined keys so PATCH only touches what was sent. */
function compact(o) {
    return Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined));
}
function slugify(text) {
    const map = {
        а: "a", б: "b", в: "v", г: "g", д: "d", е: "e", ё: "e", ж: "zh", з: "z", и: "i", й: "y",
        к: "k", л: "l", м: "m", н: "n", о: "o", п: "p", р: "r", с: "s", т: "t", у: "u", ф: "f",
        х: "h", ц: "ts", ч: "ch", ш: "sh", щ: "sch", ъ: "", ы: "y", ь: "", э: "e", ю: "yu", я: "ya",
    };
    const base = text
        .toLowerCase()
        .trim()
        .split("")
        .map((c) => map[c] ?? c)
        .join("")
        .replace(/\s+/g, "-")
        .replace(/[^a-z0-9-]+/g, "")
        .replace(/-+/g, "-")
        .replace(/^-|-$/g, "");
    return base || `item-${Date.now().toString(36)}`;
}
//# sourceMappingURL=util.js.map