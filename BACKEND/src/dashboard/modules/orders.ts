import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { reverseOrderLoyalty } from "../../mobile_application/modules/loyalty/loyalty.service";
import { compact, idParam, run, str } from "../util";

/** Cancelled or refunded orders give back their points effect. */
async function maybeReverseLoyalty(id: number, status?: string, paymentStatus?: string) {
  const cancelled = status === "cancelled" || paymentStatus === "Cancelled" || paymentStatus === "Refunded";
  if (!cancelled) return undefined;
  try {
    return await reverseOrderLoyalty(id);
  } catch (err) {
    // The order change itself is already saved; don't fail the request.
    console.error(`Failed to reverse loyalty for order ${id}:`, err);
    return undefined;
  }
}

export const ordersRouter = Router();

/**
 * Appends `{ status, at }` to the order's status history. Never throws: before
 * migration 005 the column doesn't exist and the order change still counts.
 */
export async function addStatusHistory(id: number, status: string) {
  try {
    const { data, error } = await supabase.from("Order").select("statusHistory").eq("id", id).maybeSingle();
    if (error || !data) return;
    const list = Array.isArray(data.statusHistory) ? data.statusHistory : [];
    if (list.length && list[list.length - 1]?.status === status) return;
    await supabase
      .from("Order")
      .update({ statusHistory: [...list, { status, at: new Date().toISOString() }] })
      .eq("id", id);
  } catch {
    /* optional */
  }
}

/** Orders still "active" after this long are shown apart as "stuck". */
export const STALE_HOURS = 48;

export const ORDER_STATUSES = ["pending", "preparing", "ready", "completed", "cancelled"];
// Same spelling the payment flow writes (payment.service: "Pending" / "Paid" / "Cancelled").
export const PAYMENT_STATUSES = ["Pending", "Paid", "Cancelled", "Failed", "Refunded"];

/**
 * A "real" order: paid by card, or cash on delivery. Card orders whose payment
 * page was opened but never completed stay "Pending" and are hidden unless
 * the dashboard asks for them (?unpaid=1), so the kitchen never prepares them.
 */
export const REAL_ORDER = "paymentStatus.in.(Paid,paid,Refunded),paymentMethod.eq.cod";
const PAID_OR_CASH = "paymentStatus.in.(Paid,paid),paymentMethod.eq.cod";

const SELECT = `
  *,
  User(id, email, name, avatarUrl),
  OrderItem!OrderItem_orderId_fkey(id, menuItemId, titleSnap, optionsSnap, unitPrice, quantity, lineTotal)
`;

ordersRouter.get("/", async (req, res) => {
  const page = Math.max(1, Number(req.query.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(req.query.limit) || 25));

  let q = supabase.from("Order").select(SELECT, { count: "exact" }).order("createdAt", { ascending: false });

  const status = String(req.query.status ?? "");
  if (status === "active") q = q.in("status", ["pending", "preparing", "ready"]);
  else if (ORDER_STATUSES.includes(status)) q = q.eq("status", status);

  // Branch: the app stores the branch code in addressSnapshot.branchId.
  const branch = String(req.query.branch ?? "").trim();
  if (branch === "none") q = q.is("addressSnapshot->>branchId", null);
  else if (branch) q = q.eq("addressSnapshot->>branchId", branch);

  if (req.query.from) q = q.gte("createdAt", String(req.query.from));
  if (req.query.to) q = q.lte("createdAt", String(req.query.to));

  const search = String(req.query.search ?? "").trim().replace(/^#/, "");
  if (search) {
    if (/^\d+$/.test(search)) q = q.eq("id", Number(search));
    else {
      const users = await run<{ id: number }[]>(
        supabase
          .from("User")
          .select("id")
          .or(`email.ilike.%${search.replace(/[,()%_\\]/g, "")}%,name.ilike.%${search.replace(/[,()%_\\]/g, "")}%`)
          .limit(200)
      );
      q = q.in("userId", users.length ? users.map((u) => u.id) : [-1]);
    }
  }

  // Looking up an order by its number always finds it, paid or not.
  const byNumber = /^\d+$/.test(search);
  if (req.query.unpaid === "1") {
    if (!byNumber) q = q.not("paymentStatus", "in", "(Paid,paid,Refunded)").neq("paymentMethod", "cod");
  } else if (!byNumber) {
    q = q.or(status === "active" ? PAID_OR_CASH : REAL_ORDER);
  }

  q = q.range((page - 1) * limit, page * limit - 1);
  const { data, error, count } = await q;
  if (error) throw error;

  // Count of orders the kitchen still has to handle — shown as a badge.
  // Orders forgotten for days ("stuck") don't count: they aren't real work.
  const staleBefore = new Date(Date.now() - STALE_HOURS * 36e5).toISOString();
  const { count: activeCount } = await supabase
    .from("Order")
    .select("id", { count: "exact", head: true })
    .in("status", ["pending", "preparing", "ready"])
    .gte("createdAt", staleBefore)
    .or(PAID_OR_CASH);
  const { count: staleCount } = await supabase
    .from("Order")
    .select("id", { count: "exact", head: true })
    .in("status", ["pending", "preparing", "ready"])
    .lt("createdAt", staleBefore)
    .or(PAID_OR_CASH);

  const { count: unpaidCount } = await supabase
    .from("Order")
    .select("id", { count: "exact", head: true })
    .not("paymentStatus", "in", "(Paid,paid,Refunded)")
    .neq("paymentMethod", "cod");

  res.json({
    data,
    activeCount: activeCount ?? 0,
    staleCount: staleCount ?? 0,
    staleHours: STALE_HOURS,
    unpaidCount: unpaidCount ?? 0,
    pagination: { total: count ?? 0, page, limit, totalPages: Math.max(1, Math.ceil((count ?? 0) / limit)) },
  });
});

ordersRouter.get("/:id", async (req, res) => {
  const data = await run(supabase.from("Order").select(SELECT).eq("id", idParam(req)).maybeSingle());
  if (!data) throw new HttpError(404, "Order not found");
  res.json({ data });
});

ordersRouter.patch("/:id", async (req, res) => {
  const id = idParam(req);
  const { status, paymentStatus } = req.body || {};
  if (status !== undefined && !ORDER_STATUSES.includes(status)) throw new HttpError(400, "Unknown order status");
  if (paymentStatus !== undefined && !PAYMENT_STATUSES.includes(paymentStatus)) throw new HttpError(400, "Unknown payment status");

  const patch = compact({ status, paymentStatus, notes: str(req.body?.notes, "Notes", { max: 1000 }) });
  if (Object.keys(patch).length === 0) throw new HttpError(400, "Nothing to update");

  await run(supabase.from("Order").update(patch).eq("id", id), "order");
  if (status) await addStatusHistory(id, status);
  const data = await run(supabase.from("Order").select(SELECT).eq("id", id).single(), "order");
  const loyalty = await maybeReverseLoyalty(id, status, paymentStatus);
  res.json({ data, loyalty });
});

// Backwards compatible with the old dashboard.
ordersRouter.put("/:id/status", async (req, res) => {
  const status = req.body?.status;
  if (!ORDER_STATUSES.includes(status)) throw new HttpError(400, "Unknown order status");
  const id = idParam(req);
  const data = await run(supabase.from("Order").update({ status }).eq("id", id).select().single(), "order");
  await addStatusHistory(id, status);
  await maybeReverseLoyalty(id, status);
  res.json({ data });
});
