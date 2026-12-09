"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.supportRouter = void 0;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const mailer_1 = require("../../core/config/mailer");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.supportRouter = (0, express_1.Router)();
exports.supportRouter.get("/", async (req, res) => {
    let q = supabase_1.supabase.from("SupportTicket").select("*").order("updatedAt", { ascending: false }).limit(200);
    const status = String(req.query.status ?? "");
    if (status === "open" || status === "closed")
        q = q.eq("status", status);
    const { data, error } = await q;
    if (error) {
        if ((0, util_1.isMissingTable)(error))
            return res.json({ data: [], needsMigration: true });
        throw error;
    }
    res.json({ data });
});
async function getTicket(id) {
    const t = await (0, util_1.run)(supabase_1.supabase.from("SupportTicket").select("*").eq("id", id).maybeSingle(), "ticket");
    if (!t)
        throw new errorHandler_1.HttpError(404, "Ticket not found");
    return t;
}
exports.supportRouter.post("/:id/reply", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const message = (0, util_1.str)(req.body?.message, "Message", { required: true, max: 4000 });
    const admin = req.admin;
    const t = await getTicket(id);
    const messages = [...(t.messages ?? []), { sender: "admin", message, createdAt: new Date().toISOString(), author: admin?.name || admin?.email }];
    // The app has no inbox, so the answer goes to the customer's e-mail.
    let emailed = false;
    if (t.email) {
        try {
            await (0, mailer_1.sendEmail)({
                to: t.email,
                subject: `Re: обращение #${t.id}`,
                text: `${message}\n\n—\nAdam&Eva\n\nВаше обращение:\n${(t.messages?.[0]?.message ?? "").slice(0, 1000)}`,
            });
            emailed = true;
        }
        catch (e) {
            console.error("Support reply e-mail failed:", e?.message || e);
        }
    }
    const data = await (0, util_1.run)(supabase_1.supabase.from("SupportTicket").update({ messages, updatedAt: new Date().toISOString() }).eq("id", id).select().single(), "ticket");
    res.json({ data, emailed });
});
exports.supportRouter.patch("/:id", async (req, res) => {
    const id = (0, util_1.idParam)(req);
    const status = req.body?.status;
    if (!["open", "closed"].includes(status))
        throw new errorHandler_1.HttpError(400, "Status must be open or closed");
    await getTicket(id);
    const data = await (0, util_1.run)(supabase_1.supabase.from("SupportTicket").update({ status, updatedAt: new Date().toISOString() }).eq("id", id).select().single(), "ticket");
    res.json({ data });
});
exports.supportRouter.delete("/:id", async (req, res) => {
    await (0, util_1.run)(supabase_1.supabase.from("SupportTicket").delete().eq("id", (0, util_1.idParam)(req)), "ticket");
    res.json({ ok: true });
});
//# sourceMappingURL=support.js.map