import { Request } from "express";
import { HttpError } from "../core/middlewares/errorHandler";

/** Postgres / PostgREST error → HttpError with a message the dashboard can show. */
export function dbError(err: any, what = "record"): never {
  const code = err?.code;
  if (code === "23503") {
    throw new HttpError(
      409,
      `This ${what} is used elsewhere (orders, carts…) and can't be deleted. Disable it instead.`
    );
  }
  if (code === "23505") throw new HttpError(409, `A ${what} with the same value already exists.`);
  if (code === "22P02" || code === "23502" || code === "23514") {
    throw new HttpError(400, err?.message || "Invalid value");
  }
  if (isMissingTable(err)) {
    throw new HttpError(
      503,
      "Database table/column is missing. Run BACKEND/supabase/migrations/001_admin_dashboard.sql in Supabase → SQL editor."
    );
  }
  throw err;
}

export function isMissingTable(err: any): boolean {
  const msg = String(err?.message ?? "");
  return (
    err?.code === "42P01" ||
    err?.code === "PGRST205" ||
    err?.code === "PGRST204" || // unknown column
    err?.code === "42703" ||
    /does not exist|could not find the/i.test(msg)
  );
}

/** Runs a Supabase query and returns data, mapping errors. */
export async function run<T = any>(q: PromiseLike<{ data: any; error: any }>, what?: string): Promise<T> {
  const { data, error } = await q;
  if (error) dbError(error, what);
  return data as T;
}

export function idParam(req: Request, name = "id"): number {
  const id = Number(req.params[name]);
  if (!Number.isInteger(id) || id <= 0) throw new HttpError(400, `Invalid ${name}`);
  return id;
}

export function str(v: unknown, field: string, opts: { required?: boolean; max?: number } = {}) {
  if (v === undefined || v === null || (typeof v === "string" && v.trim() === "")) {
    if (opts.required) throw new HttpError(400, `${field} is required`);
    return v === undefined ? undefined : null;
  }
  if (typeof v !== "string") throw new HttpError(400, `${field} must be text`);
  const s = v.trim();
  if (opts.max && s.length > opts.max) throw new HttpError(400, `${field} is too long`);
  return s;
}

export function numField(
  v: unknown,
  field: string,
  opts: { required?: boolean; min?: number; max?: number; int?: boolean } = {}
) {
  if (v === undefined || v === null || v === "") {
    if (opts.required) throw new HttpError(400, `${field} is required`);
    return v === undefined ? undefined : null;
  }
  const n = Number(v);
  if (!Number.isFinite(n)) throw new HttpError(400, `${field} must be a number`);
  if (opts.int && !Number.isInteger(n)) throw new HttpError(400, `${field} must be a whole number`);
  if (opts.min !== undefined && n < opts.min) throw new HttpError(400, `${field} must be ≥ ${opts.min}`);
  if (opts.max !== undefined && n > opts.max) throw new HttpError(400, `${field} must be ≤ ${opts.max}`);
  return n;
}

export function bool(v: unknown, field: string) {
  if (v === undefined) return undefined;
  if (typeof v !== "boolean") throw new HttpError(400, `${field} must be true/false`);
  return v;
}

/** Drops undefined keys so PATCH only touches what was sent. */
export function compact<T extends Record<string, any>>(o: T): Partial<T> {
  return Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined)) as Partial<T>;
}

export function slugify(text: string): string {
  const map: Record<string, string> = {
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
