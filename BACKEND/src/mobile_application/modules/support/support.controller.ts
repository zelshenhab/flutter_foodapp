import { Request, Response } from "express";
import { supabase } from "../../../core/config/supabase";
import { verifyTokenSafe } from "../../../core/utils/jwt";
import { HttpError } from "../../../core/middlewares/errorHandler";

const TOPICS = ["order_issue", "payment", "refund", "other"];

/** Creates a support ticket. Works for guests too; a signed-in user is linked. */
export async function createTicket(req: Request, res: Response) {
  const message = String(req.body?.message ?? "").trim();
  if (!message) throw new HttpError(400, "message is required");
  if (message.length > 4000) throw new HttpError(400, "message is too long");

  const topic = TOPICS.includes(req.body?.topic) ? req.body.topic : "other";
  const orderId = String(req.body?.orderId ?? "").trim().slice(0, 40) || null;

  let user: { id: number; email: string; name: string | null } | null = null;
  const header = req.headers.authorization || "";
  if (header.startsWith("Bearer ")) {
    const { valid, payload } = verifyTokenSafe<{ id: number }>(header.slice(7).trim());
    if (valid && payload?.id) {
      const { data } = await supabase.from("User").select("id, email, name").eq("id", payload.id).maybeSingle();
      user = data;
    }
  }
  const email = user?.email ?? (String(req.body?.email ?? "").trim() || null);

  const now = new Date().toISOString();
  const { data, error } = await supabase
    .from("SupportTicket")
    .insert({
      userId: user?.id ?? null,
      email,
      name: user?.name ?? null,
      topic,
      orderId,
      status: "open",
      messages: [{ sender: "user", message, createdAt: now }],
      createdAt: now,
      updatedAt: now,
    })
    .select("id")
    .single();

  if (error) throw error;
  res.status(201).json({ id: data.id, message: "Support ticket created" });
}

function requireUserId(req: Request): number {
  const header = req.headers.authorization || "";
  if (!header.startsWith("Bearer ")) throw new HttpError(401, "Unauthorized");
  const { valid, payload } = verifyTokenSafe<{ id: number }>(header.slice(7).trim());
  if (!valid || !payload?.id) throw new HttpError(401, "Unauthorized");
  return payload.id;
}

const TICKET_FIELDS = "id, topic, orderId, status, messages, createdAt, updatedAt";

/** The signed-in customer's own tickets with the whole conversation. */
export async function listMyTickets(req: Request, res: Response) {
  const userId = requireUserId(req);
  const { data, error } = await supabase
    .from("SupportTicket")
    .select(TICKET_FIELDS)
    .eq("userId", userId)
    .order("updatedAt", { ascending: false })
    .limit(50);
  if (error) throw error;
  res.set("Cache-Control", "no-store");
  res.json({ data: data ?? [] });
}

/** Customer answers in one of their tickets; it re-opens for the admin. */
export async function addMyMessage(req: Request, res: Response) {
  const userId = requireUserId(req);
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new HttpError(400, "Invalid id");
  const message = String(req.body?.message ?? "").trim();
  if (!message) throw new HttpError(400, "message is required");
  if (message.length > 4000) throw new HttpError(400, "message is too long");

  const { data: t, error } = await supabase.from("SupportTicket").select("id, userId, messages").eq("id", id).maybeSingle();
  if (error) throw error;
  if (!t || t.userId !== userId) throw new HttpError(404, "Ticket not found");

  const now = new Date().toISOString();
  const messages = [...((t.messages as any[]) ?? []), { sender: "user", message, createdAt: now }];
  const { data, error: upErr } = await supabase
    .from("SupportTicket")
    .update({ messages, status: "open", updatedAt: now })
    .eq("id", id)
    .select(TICKET_FIELDS)
    .single();
  if (upErr) throw upErr;
  res.json({ data });
}
