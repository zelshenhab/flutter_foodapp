import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, idParam, numField, run, slugify, str } from "../util";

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
  res.json({ data: await run(q) });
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
