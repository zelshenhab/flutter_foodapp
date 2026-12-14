import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { sendEmail } from "../../core/config/mailer";
import { HttpError } from "../../core/middlewares/errorHandler";
import { idParam, isMissingTable, run, str } from "../util";

export const supportRouter = Router();

type Msg = { sender: "user" | "admin"; message: string; createdAt: string; author?: string };

supportRouter.get("/", async (req, res) => {
  let q = supabase.from("SupportTicket").select("*").order("updatedAt", { ascending: false }).limit(200);
  const status = String(req.query.status ?? "");
  if (status === "open" || status === "closed") q = q.eq("status", status);
  const { data, error } = await q;
  if (error) {
    if (isMissingTable(error)) return res.json({ data: [], needsMigration: true });
    throw error;
  }
  res.json({ data });
});

/** Open tickets whose last message is the customer's (waiting for an answer). */
supportRouter.get("/count", async (_req, res) => {
  const { data, error } = await supabase.from("SupportTicket").select("messages").eq("status", "open").limit(500);
  if (error) {
    if (isMissingTable(error)) return res.json({ waiting: 0 });
    throw error;
  }
  const waiting = (data ?? []).filter((t: any) => {
    const m = Array.isArray(t.messages) ? t.messages : [];
    return m.length === 0 || m[m.length - 1]?.sender !== "admin";
  }).length;
  res.json({ waiting });
});

async function getTicket(id: number) {
  const t = await run<any>(supabase.from("SupportTicket").select("*").eq("id", id).maybeSingle(), "ticket");
  if (!t) throw new HttpError(404, "Ticket not found");
  return t;
}

supportRouter.post("/:id/reply", async (req, res) => {
  const id = idParam(req);
  const message = str(req.body?.message, "Message", { required: true, max: 4000 })!;
  const t = await getTicket(id);

  const messages: Msg[] = [...(t.messages ?? []), { sender: "admin", message, createdAt: new Date().toISOString() }];

  // Shown in the app under "My messages"; also e-mailed so it's seen sooner.
  let emailed = false;
  if (t.email) {
    try {
      await sendEmail({
        to: t.email,
        subject: `Re: обращение #${t.id}`,
        text: `${message}\n\n—\nAdam&Eva\n\nВаше обращение:\n${(t.messages?.[0]?.message ?? "").slice(0, 1000)}`,
      });
      emailed = true;
    } catch (e: any) {
      console.error("Support reply e-mail failed:", e?.message || e);
    }
  }

  const data = await run(
    supabase.from("SupportTicket").update({ messages, updatedAt: new Date().toISOString() }).eq("id", id).select().single(),
    "ticket"
  );
  res.json({ data, emailed });
});

supportRouter.patch("/:id", async (req, res) => {
  const id = idParam(req);
  const status = req.body?.status;
  if (!["open", "closed"].includes(status)) throw new HttpError(400, "Status must be open or closed");
  await getTicket(id);
  const data = await run(
    supabase.from("SupportTicket").update({ status, updatedAt: new Date().toISOString() }).eq("id", id).select().single(),
    "ticket"
  );
  res.json({ data });
});

supportRouter.delete("/:id", async (req, res) => {
  await run(supabase.from("SupportTicket").delete().eq("id", idParam(req)), "ticket");
  res.json({ ok: true });
});
