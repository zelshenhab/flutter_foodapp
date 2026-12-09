import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, idParam, numField, run, str } from "../util";

export const usersRouter = Router();

const ROLES = ["customer", "manager", "admin"];
const FIELDS = "id, email, name, avatarUrl, role, blocked, createdAt, lastActiveAt, loyaltyPoints, totalPointsEarned, totalPointsRedeemed";

usersRouter.get("/", async (req, res) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 25));
  let q = supabase.from("User").select(FIELDS, { count: "exact" }).order("createdAt", { ascending: false });

  const search = String(req.query.search ?? "").trim().replace(/[,()%_\\]/g, "");
  if (search) {
    q = /^\d+$/.test(search)
      ? q.or(`id.eq.${search},email.ilike.%${search}%`)
      : q.or(`email.ilike.%${search}%,name.ilike.%${search}%`);
  }
  if (req.query.role && ROLES.includes(String(req.query.role))) q = q.eq("role", String(req.query.role));
  if (req.query.blocked === "true") q = q.eq("blocked", true);

  const { data, error, count } = await q.range((page - 1) * limit, page * limit - 1);
  if (error) throw error;
  res.json({
    data,
    pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
  });
});

usersRouter.get("/:id", async (req, res) => {
  const id = idParam(req);
  const user = await run(supabase.from("User").select(FIELDS).eq("id", id).maybeSingle());
  if (!user) throw new HttpError(404, "User not found");

  const [orders, transactions] = await Promise.all([
    run<any[]>(
      supabase.from("Order").select("id, status, total, paymentStatus, createdAt").eq("userId", id).order("createdAt", { ascending: false }).limit(20)
    ),
    supabase.from("LoyaltyTransaction").select("*").eq("userId", id).order("createdAt", { ascending: false }).limit(20),
  ]);

  res.json({ data: { ...user, orders, transactions: transactions.data ?? [] } });
});

usersRouter.patch("/:id", async (req, res) => {
  const id = idParam(req);
  const admin = (req as any).admin;
  const role = req.body?.role;
  if (role !== undefined && !ROLES.includes(role)) throw new HttpError(400, "Unknown role");

  const blocked = bool(req.body?.blocked, "Blocked");
  if (id === admin?.id && (blocked === true || (role !== undefined && role === "customer"))) {
    throw new HttpError(400, "You can't block yourself or remove your own admin access");
  }

  const patch = compact({ name: str(req.body?.name, "Name", { max: 80 }), role, blocked });
  if (Object.keys(patch).length === 0) throw new HttpError(400, "Nothing to update");

  const data = await run(supabase.from("User").update(patch).eq("id", id).select(FIELDS).single(), "user");

  // A blocked user is signed out everywhere.
  if (blocked === true) {
    await supabase.from("RefreshToken").update({ revoked: true, revokedAt: new Date().toISOString() }).eq("userId", id).eq("revoked", false);
  }
  res.json({ data });
});

/** Add or remove bonus points (delta can be negative). */
usersRouter.post("/:id/points", async (req, res) => {
  const id = idParam(req);
  const delta = numField(req.body?.delta, "Points", { required: true, int: true, min: -1_000_000, max: 1_000_000 })!;
  if (delta === 0) throw new HttpError(400, "Points must not be 0");
  const reason = str(req.body?.reason, "Reason", { max: 200 }) || "Adjusted by admin";

  const user = await run<any>(
    supabase.from("User").select("loyaltyPoints, totalPointsEarned, totalPointsRedeemed").eq("id", id).maybeSingle()
  );
  if (!user) throw new HttpError(404, "User not found");

  const current = Number(user.loyaltyPoints ?? 0);
  const next = Math.max(0, current + delta);
  const applied = next - current;

  const data = await run(
    supabase
      .from("User")
      .update({
        loyaltyPoints: next,
        ...(applied > 0 ? { totalPointsEarned: Number(user.totalPointsEarned ?? 0) + applied } : {}),
      })
      .eq("id", id)
      .select(FIELDS)
      .single()
  );

  const { error: txError } = await supabase.from("LoyaltyTransaction").insert({
    userId: id,
    points: applied,
    type: "admin_adjustment",
    description: reason,
  });
  if (txError) console.error("Failed to record admin points adjustment:", txError);

  res.json({ data });
});
