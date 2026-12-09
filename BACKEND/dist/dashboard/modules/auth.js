"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminAuthRouter = exports.ADMIN_ROLES = void 0;
exports.requireAdmin = requireAdmin;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const jwt_1 = require("../../core/utils/jwt");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const authSvc = __importStar(require("../../mobile_application/modules/auth/auth.service"));
exports.ADMIN_ROLES = ["admin", "manager"];
/** Emails allowed in even if their role isn't set yet (bootstrap the first admin). */
function envAdmins() {
    return (process.env.ADMIN_EMAILS || "")
        .split(",")
        .map((e) => e.trim().toLowerCase())
        .filter(Boolean);
}
async function findUserByEmail(email) {
    const { data } = await supabase_1.supabase
        .from("User")
        .select("id, email, name, role, blocked")
        // ilike = case-insensitive; escape the LIKE wildcards so input can't match others.
        .ilike("email", email.replace(/[\\%_]/g, "\\$&"))
        .maybeSingle();
    return data;
}
function isAdminUser(user, email) {
    if (user?.blocked)
        return false;
    if (user && exports.ADMIN_ROLES.includes(String(user.role ?? "")))
        return true;
    const e = (user?.email ?? email ?? "").toLowerCase();
    return envAdmins().includes(e);
}
/** Protects every /api/admin route except /auth/*. */
async function requireAdmin(req, _res, next) {
    const header = req.headers.authorization || "";
    const token = header.startsWith("Bearer ") ? header.slice(7).trim() : "";
    if (!token)
        throw new errorHandler_1.HttpError(401, "Unauthorized");
    const { valid, expired, payload } = (0, jwt_1.verifyTokenSafe)(token);
    if (!valid || !payload?.id)
        throw new errorHandler_1.HttpError(401, expired ? "Token expired" : "Invalid token");
    const { data: user } = await supabase_1.supabase
        .from("User")
        .select("id, email, name, role, blocked")
        .eq("id", payload.id)
        .maybeSingle();
    if (!user || !isAdminUser(user))
        throw new errorHandler_1.HttpError(403, "Admin access only");
    req.admin = user;
    next();
}
exports.adminAuthRouter = (0, express_1.Router)();
exports.adminAuthRouter.post("/request", async (req, res) => {
    const email = String(req.body?.email ?? "").trim().toLowerCase();
    if (!email)
        throw new errorHandler_1.HttpError(400, "email is required");
    const user = await findUserByEmail(email);
    if (!isAdminUser(user, email))
        throw new errorHandler_1.HttpError(403, "This email doesn't have admin access");
    const data = await authSvc.requestOtp(user?.email ?? email);
    res.json(data);
});
exports.adminAuthRouter.post("/verify", async (req, res) => {
    const email = String(req.body?.email ?? "").trim().toLowerCase();
    const { requestId, code } = req.body || {};
    if (!email || !requestId || !code)
        throw new errorHandler_1.HttpError(400, "email, requestId and code are required");
    const existing = await findUserByEmail(email);
    if (!isAdminUser(existing, email))
        throw new errorHandler_1.HttpError(403, "This email doesn't have admin access");
    const result = await authSvc.verifyOtp(existing?.email ?? email, String(requestId), String(code), req.headers["user-agent"], req.ip);
    const { deviceToken: _ignored, ...session } = result;
    res.json(session);
});
exports.adminAuthRouter.get("/me", requireAdmin, (req, res) => {
    res.json({ user: req.admin });
});
//# sourceMappingURL=auth.js.map