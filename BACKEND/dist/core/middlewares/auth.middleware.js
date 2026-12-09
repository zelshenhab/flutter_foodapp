"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.requireAuth = requireAuth;
const jwt_1 = require("../utils/jwt");
/**
 * Requires a valid `Authorization: Bearer <access token>` header.
 * Uses the same secret as the token signer (core/utils/jwt), so tokens issued
 * by /auth/otp/verify and /auth/refresh are always accepted here.
 */
function requireAuth(req, res, next) {
    const authHeader = req.headers.authorization || "";
    const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
    if (!token) {
        return res.status(401).json({ success: false, error: "No token provided", message: "Unauthorized" });
    }
    const { valid, expired, payload } = (0, jwt_1.verifyTokenSafe)(token);
    if (!valid || !payload) {
        const message = expired ? "Token expired" : "Invalid token";
        return res.status(401).json({ success: false, error: message, message });
    }
    req.user = payload;
    next();
}
//# sourceMappingURL=auth.middleware.js.map