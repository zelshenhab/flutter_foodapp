"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.createTicket = createTicket;
const supabase_1 = require("../../../core/config/supabase");
const jwt_1 = require("../../../core/utils/jwt");
const errorHandler_1 = require("../../../core/middlewares/errorHandler");
const TOPICS = ["order_issue", "payment", "refund", "other"];
/** Creates a support ticket. Works for guests too; a signed-in user is linked. */
async function createTicket(req, res) {
    const message = String(req.body?.message ?? "").trim();
    if (!message)
        throw new errorHandler_1.HttpError(400, "message is required");
    if (message.length > 4000)
        throw new errorHandler_1.HttpError(400, "message is too long");
    const topic = TOPICS.includes(req.body?.topic) ? req.body.topic : "other";
    const orderId = String(req.body?.orderId ?? "").trim().slice(0, 40) || null;
    let user = null;
    const header = req.headers.authorization || "";
    if (header.startsWith("Bearer ")) {
        const { valid, payload } = (0, jwt_1.verifyTokenSafe)(header.slice(7).trim());
        if (valid && payload?.id) {
            const { data } = await supabase_1.supabase.from("User").select("id, email, name").eq("id", payload.id).maybeSingle();
            user = data;
        }
    }
    const email = user?.email ?? (String(req.body?.email ?? "").trim() || null);
    const now = new Date().toISOString();
    const { data, error } = await supabase_1.supabase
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
    if (error)
        throw error;
    res.status(201).json({ id: data.id, message: "Support ticket created" });
}
//# sourceMappingURL=support.controller.js.map