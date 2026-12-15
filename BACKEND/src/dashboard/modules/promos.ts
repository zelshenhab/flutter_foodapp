import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, idParam, isMissingTable, numField, run, str } from "../util";

export const promosRouter = Router();

function fields(body: any, creating: boolean) {
  const type = body?.type;
  if ((creating || type !== undefined) && !["percent", "fixed"].includes(type)) {
    throw new HttpError(400, "Type must be percent or fixed");
  }
  const value = numField(body?.value, "Value", { required: creating, min: 0.01, max: 1_000_000 });
  if (type === "percent" && value != null && value > 100) throw new HttpError(400, "Percent can't be more than 100");

  const code = str(body?.code, "Code", { required: creating, max: 40 });
  const out = compact({
    code: code ? code.toUpperCase().replace(/\s+/g, "") : code ?? undefined,
    title: str(body?.title, "Title", { required: creating, max: 120 }) ?? undefined,
    // Shown on the promo card in the app — required for new codes.
    description: str(body?.description, "Description", { required: creating, max: 1000 }),
    type,
    value: value ?? undefined,
    validFrom: str(body?.validFrom, "Valid from"),
    validTo: str(body?.validTo, "Valid to"),
    minSubtotal: numField(body?.minSubtotal, "Minimum order", { min: 0 }),
    usageLimit: numField(body?.usageLimit, "Usage limit", { min: 0, int: true, max: 1_000_000 }),
    active: bool(body?.active, "Active"),
  });
  if (out.validFrom && out.validTo && new Date(out.validFrom) > new Date(out.validTo)) {
    throw new HttpError(400, "Start date is after end date");
  }
  return out;
}

/** "First order only" is a newer column (migration 005): saved on its own. */
async function saveFirstOrder(id: number, v: unknown) {
  const flag = bool(v, "First order only");
  if (flag === undefined) return;
  const { error } = await supabase.from("Promo").update({ firstOrderOnly: flag }).eq("id", id);
  if (error) {
    if (isMissingTable(error)) {
      throw new HttpError(503, "Run BACKEND/supabase/migrations/005_dashboard_v2.sql in Supabase → SQL editor to use \"first order only\".");
    }
    throw error;
  }
}

promosRouter.get("/", async (_req, res) => {
  // Codes past their end date switch themselves off.
  const now = new Date().toISOString();
  await supabase.from("Promo").update({ active: false }).eq("active", true).lt("validTo", now);

  const promos = await run<any[]>(supabase.from("Promo").select("*").order("id", { ascending: false }));
  const usage = await supabase.from("PromoUsage").select("promoId, orderId, discountAmount");
  const rows = usage.data ?? [];

  // Revenue brought by each code = totals of the orders it was used on.
  const orderIds = [...new Set(rows.map((u: any) => u.orderId).filter(Boolean))];
  const totals = new Map<number, number>();
  for (let i = 0; i < orderIds.length; i += 300) {
    const { data } = await supabase.from("Order").select("id, total, status").in("id", orderIds.slice(i, i + 300));
    for (const o of data ?? []) if (o.status !== "cancelled") totals.set(o.id, Number(o.total || 0));
  }

  const stats = new Map<number, { used: number; revenue: number; discount: number }>();
  for (const u of rows as any[]) {
    const e = stats.get(u.promoId) ?? { used: 0, revenue: 0, discount: 0 };
    e.used++;
    e.revenue += totals.get(u.orderId) ?? 0;
    e.discount += Number(u.discountAmount || 0);
    stats.set(u.promoId, e);
  }
  res.json({
    data: promos.map((p) => {
      const st = stats.get(p.id) ?? { used: 0, revenue: 0, discount: 0 };
      return { ...p, usedCount: st.used, revenue: st.revenue, discountTotal: st.discount };
    }),
  });
});

promosRouter.post("/", async (req, res) => {
  const data = await run(supabase.from("Promo").insert({ active: true, ...fields(req.body, true) }).select().single(), "promo code");
  await saveFirstOrder(data.id, req.body?.firstOrderOnly);
  res.status(201).json({ data });
});

promosRouter.patch("/:id", async (req, res) => {
  const id = idParam(req);
  const f = fields(req.body, false);
  const data = Object.keys(f).length
    ? await run(supabase.from("Promo").update(f).eq("id", id).select().single(), "promo code")
    : await run(supabase.from("Promo").select("*").eq("id", id).single(), "promo code");
  await saveFirstOrder(id, req.body?.firstOrderOnly);
  res.json({ data: { ...data, ...(req.body?.firstOrderOnly !== undefined ? { firstOrderOnly: req.body.firstOrderOnly } : {}) } });
});

promosRouter.delete("/:id", async (req, res) => {
  await run(supabase.from("Promo").delete().eq("id", idParam(req)), "promo code");
  res.json({ ok: true });
});
