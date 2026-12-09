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
