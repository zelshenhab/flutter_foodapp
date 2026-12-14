import { byPosition } from "../../mobile_application/modules/menu/menu.service";
import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, idParam, isMissingTable, numField, run, slugify, str } from "../util";

export const menuRouter = Router();

async function uniqueSlug(table: "Category" | "MenuItem", title: string, exceptId?: number) {
  const base = slugify(title);
  const rows = await run<{ id: number; slug: string }[]>(
    supabase.from(table).select("id, slug").ilike("slug", `${base}%`)
  );
  const taken = new Set(rows.filter((r) => r.id !== exceptId).map((r) => r.slug));
  if (!taken.has(base)) return base;
  let i = 2;
  while (taken.has(`${base}-${i}`)) i++;
  return `${base}-${i}`;
}

/* ---------------- CATEGORIES ---------------- */

menuRouter.get("/categories", async (_req, res) => {
  const cats = await run<any[]>(supabase.from("Category").select("*").order("position").order("id"));
  const items = await run<{ categoryId: number; isActive: boolean }[]>(
    supabase.from("MenuItem").select("categoryId, isActive")
  );
  const counts = new Map<number, { total: number; active: number }>();
  for (const it of items) {
    const c = counts.get(it.categoryId) ?? { total: 0, active: 0 };
    c.total++;
    if (it.isActive) c.active++;
    counts.set(it.categoryId, c);
  }
  res.json({
    data: cats.map((c) => ({ ...c, itemCount: counts.get(c.id)?.total ?? 0, activeCount: counts.get(c.id)?.active ?? 0 })),
  });
});

menuRouter.post("/categories", async (req, res) => {
  const title = str(req.body?.title, "Title", { required: true, max: 80 })!;
  const last = await run<any[]>(supabase.from("Category").select("position").order("position", { ascending: false }).limit(1));
  const position = numField(req.body?.position, "Position", { int: true }) ?? (Number(last[0]?.position ?? -1) + 1);
  const data = await run(
    supabase.from("Category").insert({ title, slug: await uniqueSlug("Category", title), position }).select().single(),
    "category"
  );
  res.status(201).json({ data });
});

// Must be before /categories/:id
menuRouter.put("/categories/reorder", async (req, res) => {
  const ids = req.body?.ids;
  if (!Array.isArray(ids) || ids.some((x) => !Number.isInteger(x))) throw new HttpError(400, "ids must be a list of category ids");
  await Promise.all(ids.map((id: number, position: number) => run(supabase.from("Category").update({ position }).eq("id", id))));
  res.json({ ok: true });
});

menuRouter.patch("/categories/:id", async (req, res) => {
  const id = idParam(req);
  // Slug stays stable: the app uses it as the category id.
  const patch = compact({
    title: str(req.body?.title, "Title", { max: 80 }) ?? undefined,
    position: numField(req.body?.position, "Position", { int: true }) ?? undefined,
  });
  const data = await run(supabase.from("Category").update(patch).eq("id", id).select().single(), "category");
  res.json({ data });
});

menuRouter.delete("/categories/:id", async (req, res) => {
  const id = idParam(req);
  const { count } = await supabase.from("MenuItem").select("id", { count: "exact", head: true }).eq("categoryId", id);
  if ((count ?? 0) > 0) {
    throw new HttpError(409, `This category still has ${count} item(s). Move or delete them first.`);
  }
  await run(supabase.from("Category").delete().eq("id", id), "category");
  res.json({ ok: true });
});

/* ---------------- ITEMS ---------------- */

/** null = available again; ISO date = sold out until then (the dashboard sends end of today). */
function soldOutField(v: unknown): string | null | undefined {
  if (v === undefined) return undefined;
  if (v === null || v === "") return null;
  const t = new Date(String(v));
  if (Number.isNaN(t.getTime())) throw new HttpError(400, "Invalid sold-out time");
  return t.toISOString();
}

function itemFields(body: any, creating: boolean) {
  return compact({
    categoryId: numField(body?.categoryId, "Category", { required: creating, int: true }) ?? undefined,
    title: str(body?.title, "Title", { required: creating, max: 120 }) ?? undefined,
    description: str(body?.description, "Description", { max: 2000 }),
    imageUrl: str(body?.imageUrl, "Image", { max: 1000 }),
    basePrice: numField(body?.basePrice, "Price", { required: creating, min: 0, max: 1_000_000 }) ?? undefined,
    isActive: bool(body?.isActive, "Active"),
    isPopular: bool(body?.isPopular, "Popular"),
    iikoProductId: str(body?.iikoProductId, "iiko product id", { max: 100 }),
    soldOutUntil: soldOutField(body?.soldOutUntil),
  });
}

menuRouter.get("/items", async (req, res) => {
  let q = supabase.from("MenuItem").select("*").order("isPopular", { ascending: false }).order("title");
  if (req.query.categoryId) q = q.eq("categoryId", Number(req.query.categoryId));
  if (req.query.active === "true") q = q.eq("isActive", true);
  if (req.query.active === "false") q = q.eq("isActive", false);
  const search = String(req.query.search ?? "").trim();
  if (search) q = q.ilike("title", `%${search.replace(/[\\%_]/g, "\\$&")}%`);
  res.json({ data: byPosition(await run<any[]>(q)) });
});

/** Drag & drop inside a category: ids in their new order → same order in the app. */
menuRouter.put("/items/reorder", async (req, res) => {
  const ids = req.body?.ids;
  if (!Array.isArray(ids) || ids.length === 0 || ids.length > 500 || !ids.every((x: any) => Number.isInteger(x) && x > 0)) {
    throw new HttpError(400, "ids must be a list of item ids");
  }
  const results = await Promise.all(
    ids.map((id: number, position: number) => supabase.from("MenuItem").update({ position }).eq("id", id))
  );
  const failed = results.find((r) => r.error);
  if (failed?.error) {
    if (isMissingTable(failed.error)) {
      throw new HttpError(503, "Run BACKEND/supabase/migrations/005_dashboard_v2.sql in Supabase → SQL editor to reorder items.");
    }
    throw failed.error;
  }
  res.json({ ok: true });
});

/** New price for several items at once: set a price, or change by % / by ₽. */
menuRouter.post("/items/bulk-price", async (req, res) => {
  const ids = req.body?.ids;
  const mode = req.body?.mode;
  const value = Number(req.body?.value);
  if (!Array.isArray(ids) || ids.length === 0 || ids.length > 500 || !ids.every((x: any) => Number.isInteger(x) && x > 0)) {
    throw new HttpError(400, "Choose at least one item");
  }
  if (!["set", "percent", "add"].includes(mode)) throw new HttpError(400, "Unknown price change");
  if (!Number.isFinite(value)) throw new HttpError(400, "Value must be a number");
  if (mode === "set" && value <= 0) throw new HttpError(400, "Price must be more than 0");
  if (mode === "percent" && (value <= -100 || value > 1000)) throw new HttpError(400, "Percent must be between -99 and 1000");

  const items = await run<any[]>(supabase.from("MenuItem").select("id, basePrice").in("id", ids));
  const next = (p: number) => {
    const n = mode === "set" ? value : mode === "percent" ? p * (1 + value / 100) : p + value;
    return Math.max(1, Math.round(n));
  };
  await Promise.all(
    items.map((it) => run(supabase.from("MenuItem").update({ basePrice: next(Number(it.basePrice)) }).eq("id", it.id), "item"))
  );
  const data = await run<any[]>(supabase.from("MenuItem").select("*").in("id", ids));
  res.json({ data });
});

menuRouter.post("/items", async (req, res) => {
  const fields = itemFields(req.body, true) as any;
  const data = await run(
    supabase
      .from("MenuItem")
      .insert({ isActive: true, isPopular: false, ...fields, slug: await uniqueSlug("MenuItem", fields.title) })
      .select()
      .single(),
    "item"
  );
  res.status(201).json({ data });
});

menuRouter.patch("/items/:id", async (req, res) => {
  const id = idParam(req);
  const data = await run(
    supabase.from("MenuItem").update(itemFields(req.body, false)).eq("id", id).select().single(),
    "item"
  );
  res.json({ data });
});

menuRouter.delete("/items/:id", async (req, res) => {
  const id = idParam(req);
  await run(supabase.from("MenuItem").delete().eq("id", id), "item");
  res.json({ ok: true });
});
