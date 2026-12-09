import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { bool, compact, idParam, isMissingTable, numField, run, slugify, str } from "../util";

export const branchesRouter = Router();

/** Used by the app until the Branch table exists (same as the old hard-coded list). */
export const DEFAULT_BRANCHES = [
  { id: 0, code: "moskovsky", name: "Московский рынок", street: "ул. Шамиля Усманова 1", city: "Казань", phone: null, hours: null, isActive: true, position: 0 },
  { id: 0, code: "art_center", name: "ТЦ АРТ Центр", street: "ул. Николая Ершова 62", city: "Казань", phone: null, hours: null, isActive: true, position: 1 },
  { id: 0, code: "vesna_mall", name: "ТЦ Весна Молл", street: "ул. Азата Аббасова 4", city: "Казань", phone: null, hours: null, isActive: true, position: 2 },
];

export async function listBranches(activeOnly: boolean) {
  let q = supabase.from("Branch").select("*").order("position").order("id");
  if (activeOnly) q = q.eq("isActive", true);
  const { data, error } = await q;
  if (error) {
    if (isMissingTable(error)) return activeOnly ? DEFAULT_BRANCHES : [];
    throw error;
  }
  return data ?? [];
}

function fields(body: any, creating: boolean) {
  return compact({
    name: str(body?.name, "Name", { required: creating, max: 120 }) ?? undefined,
    street: str(body?.street, "Street", { required: creating, max: 200 }) ?? undefined,
    city: str(body?.city, "City", { max: 80 }),
    phone: str(body?.phone, "Phone", { max: 40 }),
    hours: str(body?.hours, "Hours", { max: 120 }),
    isActive: bool(body?.isActive, "Active"),
    position: numField(body?.position, "Position", { int: true }) ?? undefined,
  });
}

branchesRouter.get("/", async (_req, res) => {
  res.json({ data: await listBranches(false) });
});

branchesRouter.post("/", async (req, res) => {
  const f = fields(req.body, true) as any;
  const code = str(req.body?.code, "Code", { max: 60 }) || slugify(f.name).replace(/-/g, "_");
  const data = await run(supabase.from("Branch").insert({ city: "Казань", isActive: true, ...f, code }).select().single(), "branch");
  res.status(201).json({ data });
});

branchesRouter.patch("/:id", async (req, res) => {
  const data = await run(
    supabase.from("Branch").update(fields(req.body, false)).eq("id", idParam(req)).select().single(),
    "branch"
  );
  res.json({ data });
});

branchesRouter.delete("/:id", async (req, res) => {
  await run(supabase.from("Branch").delete().eq("id", idParam(req)), "branch");
  res.json({ ok: true });
});
