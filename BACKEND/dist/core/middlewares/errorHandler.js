"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.HttpError = void 0;
exports.errorHandler = errorHandler;
exports.notFoundHandler = notFoundHandler;
const jsonwebtoken_1 = require("jsonwebtoken");
/**
 * Error with an HTTP status. Throw it from services/controllers:
 *   throw new HttpError(404, "Order not found");
 * Plain objects `{ status, message }` are still supported for older code.
 */
class HttpError extends Error {
    constructor(status, message) {
        super(message);
        this.status = status;
        this.name = "HttpError";
    }
}
exports.HttpError = HttpError;
const isProd = process.env.NODE_ENV === "production";
function resolveStatus(err) {
    const raw = Number(err?.status ?? err?.statusCode);
    if (Number.isInteger(raw) && raw >= 400 && raw <= 599)
        return raw;
    return 500;
}
function errorHandler(err, req, res, _next) {
    // Response already started (e.g. streaming) — let Express close it.
    if (res.headersSent) {
        return _next(err);
    }
    const send = (status, message) => 
    // `error` is used by the admin app, `message` by the mobile app — send both.
    res.status(status).json({ success: false, error: message, message });
    // Malformed JSON body
    if (err?.type === "entity.parse.failed") {
        return send(400, "Invalid JSON in request body");
    }
    // Body too large
    if (err?.type === "entity.too.large") {
        return send(413, "Request body is too large");
    }
    // Real JWT errors only (not any message that happens to contain "token")
    if (err instanceof jsonwebtoken_1.TokenExpiredError) {
        return send(401, "Your session has expired. Please log in again.");
    }
    if (err instanceof jsonwebtoken_1.JsonWebTokenError) {
        return send(401, "Invalid or missing token.");
    }
    const status = resolveStatus(err);
    const message = typeof err?.message === "string" && err.message ? err.message : "Internal server error";
    if (status >= 500) {
        console.error(`❌ ${req.method} ${req.originalUrl} →`, err);
        // Don't leak database / internal details to clients in production.
        return send(status, isProd ? "Internal server error" : message);
    }
    return send(status, message);
}
/** 404 for unknown routes (mount after all routers, before errorHandler). */
function notFoundHandler(req, res) {
    res.status(404).json({
        success: false,
        error: `Route not found: ${req.method} ${req.originalUrl}`,
        message: "Not found",
    });
}
//# sourceMappingURL=errorHandler.js.map