import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, idParam, numField, run, str } from "../util";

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
    description: str(body?.description, "Description", { max: 1000 }),
    type,
    value: value ?? undefined,
    validFrom: str(body?.validFrom, "Valid from"),
    validTo: str(body?.validTo, "Valid to"),
    minSubtotal: numField(body?.minSubtotal, "Minimum order", { min: 0 }),
    active: bool(body?.active, "Active"),
  });
  if (out.validFrom && out.validTo && new Date(out.validFrom) > new Date(out.validTo)) {
    throw new HttpError(400, "Start date is after end date");
  }
  return out;
}

promosRouter.get("/", async (_req, res) => {
  const promos = await run<any[]>(supabase.from("Promo").select("*").order("id", { ascending: false }));
  const usage = await supabase.from("PromoUsage").select("promoId");
  const counts = new Map<number, number>();
  for (const u of usage.data ?? []) counts.set(u.promoId, (counts.get(u.promoId) ?? 0) + 1);
  res.json({ data: promos.map((p) => ({ ...p, usedCount: counts.get(p.id) ?? 0 })) });
});

promosRouter.post("/", async (req, res) => {
  const data = await run(supabase.from("Promo").insert({ active: true, ...fields(req.body, true) }).select().single(), "promo code");
  res.status(201).json({ data });
});

promosRouter.patch("/:id", async (req, res) => {
  const data = await run(
    supabase.from("Promo").update(fields(req.body, false)).eq("id", idParam(req)).select().single(),
    "promo code"
  );
  res.json({ data });
});

promosRouter.delete("/:id", async (req, res) => {
  await run(supabase.from("Promo").delete().eq("id", idParam(req)), "promo code");
  res.json({ ok: true });
});
