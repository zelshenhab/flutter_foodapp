import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { applyLedgerEntry } from "../../mobile_application/modules/loyalty/loyalty.service";
import { bool, compact, idParam, numField, run, str } from "../util";

export const usersRouter = Router();

const ROLES = ["customer", "manager", "admin"];
const FIELDS = "id, email, name, avatarUrl, role, blocked, createdAt, lastActiveAt, loyaltyPoints, totalPointsEarned, totalPointsRedeemed";

type Stats = { ordersCount: number; totalSpent: number; lastOrderAt: string | null };

/** Paid (or cash), not cancelled orders per customer. */
async function orderStats(userIds?: number[]) {
  const out = new Map<number, Stats>();
  const add = (rows: any[]) => {
    for (const o of rows) {
      const e = out.get(o.userId) ?? { ordersCount: 0, totalSpent: 0, lastOrderAt: null };
      e.ordersCount++;
      e.totalSpent += Number(o.total || 0);
      if (!e.lastOrderAt || o.createdAt > e.lastOrderAt) e.lastOrderAt = o.createdAt;
      out.set(o.userId, e);
    }
  };
  const base = () =>
    supabase
      .from("Order")
      .select("userId, total, createdAt")
      .neq("status", "cancelled")
      .or("paymentStatus.in.(Paid,paid),paymentMethod.eq.cod");
  if (userIds) {
    for (let i = 0; i < userIds.length; i += 300) {
      const { data, error } = await base().in("userId", userIds.slice(i, i + 300)).limit(10000);
      if (error) throw error;
      add(data ?? []);
    }
  } else {
    for (let page = 0; page < 50; page++) {
      const { data, error } = await base().order("id").range(page * 1000, page * 1000 + 999);
      if (error) throw error;
      add(data ?? []);
      if (!data || data.length < 1000) break;
    }
  }
  return out;
}

const EMPTY: Stats = { ordersCount: 0, totalSpent: 0, lastOrderAt: null };

usersRouter.get("/", async (req, res) => {
  const all = req.query.all === "1"; // export: every match on one page
  const page = all ? 1 : Math.max(1, Number(req.query.page) || 1);
  const limit = all ? 5000 : Math.min(100, Math.max(1, Number(req.query.limit) || 25));
  const sort = String(req.query.sort ?? "new");

  let q = supabase.from("User").select(FIELDS, { count: "exact" });
  q = sort === "points" ? q.order("loyaltyPoints", { ascending: false, nullsFirst: false }) : q.order("createdAt", { ascending: false });

  const search = String(req.query.search ?? "").trim().replace(/[,()%_\\]/g, "");
  if (search) {
    q = /^\d+$/.test(search)
      ? q.or(`id.eq.${search},email.ilike.%${search}%`)
      : q.or(`email.ilike.%${search}%,name.ilike.%${search}%`);
  }
  if (req.query.role && ROLES.includes(String(req.query.role))) q = q.eq("role", String(req.query.role));
  if (req.query.blocked === "true") q = q.eq("blocked", true);

  // Sorting by money spent / orders needs every customer's totals first.
  if (sort === "spent" || sort === "orders") {
    const { data, error, count } = await q.range(0, 4999);
    if (error) throw error;
    const stats = await orderStats();
    const key = sort === "spent" ? "totalSpent" : "ordersCount";
    const rows = (data ?? [])
      .map((u: any) => ({ ...u, ...(stats.get(u.id) ?? EMPTY) }))
      .sort((x: any, y: any) => y[key] - x[key] || (y.totalSpent - x.totalSpent));
    return res.json({
      data: rows.slice((page - 1) * limit, page * limit),
      pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
    });
  }

  const { data, error, count } = await q.range((page - 1) * limit, page * limit - 1);
  if (error) throw error;
  const stats = await orderStats((data ?? []).map((u: any) => u.id));
  res.json({
    data: (data ?? []).map((u: any) => ({ ...u, ...(stats.get(u.id) ?? EMPTY) })),
    pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
  });
});

usersRouter.get("/:id", async (req, res) => {
  const id = idParam(req);
  const user = await run(supabase.from("User").select(FIELDS).eq("id", id).maybeSingle());
  if (!user) throw new HttpError(404, "User not found");

  const [orders, transactions] = await Promise.all([
    run<any[]>(
      supabase
        .from("Order")
        .select("id, status, total, paymentStatus, paymentMethod, createdAt, addressSnapshot, promoCode, OrderItem!OrderItem_orderId_fkey(titleSnap, quantity)")
        .eq("userId", id)
        .order("createdAt", { ascending: false })
        .limit(20)
    ),
    supabase.from("LoyaltyTransaction").select("*").eq("userId", id).order("createdAt", { ascending: false }).limit(20),
  ]);

  res.json({ data: { ...user, orders, transactions: transactions.data ?? [] } });
});

usersRouter.patch("/:id", async (req, res) => {
  const id = idParam(req);
  const role = req.body?.role;
  if (role !== undefined && !ROLES.includes(role)) throw new HttpError(400, "Unknown role");

  const blocked = bool(req.body?.blocked, "Blocked");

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

  // Same ledger as the app: the history row is written first, then the balance.
  await applyLedgerEntry({
    userId: id,
    type: "admin_adjustment",
    description: reason,
    amount: (balance) => Math.max(0, balance + delta) - balance,
    totals: (p) => (p > 0 ? { earned: p } : {}),
  });

  const data = await run(supabase.from("User").select(FIELDS).eq("id", id).single());
  res.json({ data });
});
