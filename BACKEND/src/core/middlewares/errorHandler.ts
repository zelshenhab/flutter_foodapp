import { Request, Response, NextFunction } from "express";
import { TokenExpiredError, JsonWebTokenError } from "jsonwebtoken";

/**
 * Error with an HTTP status. Throw it from services/controllers:
 *   throw new HttpError(404, "Order not found");
 * Plain objects `{ status, message }` are still supported for older code.
 */
export class HttpError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
    this.name = "HttpError";
  }
}

const isProd = process.env.NODE_ENV === "production";

function resolveStatus(err: any): number {
  const raw = Number(err?.status ?? err?.statusCode);
  if (Number.isInteger(raw) && raw >= 400 && raw <= 599) return raw;
  return 500;
}

export function errorHandler(err: any, req: Request, res: Response, _next: NextFunction) {
  // Response already started (e.g. streaming) — let Express close it.
  if (res.headersSent) {
    return _next(err);
  }

  const send = (status: number, message: string) =>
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
  if (err instanceof TokenExpiredError) {
    return send(401, "Your session has expired. Please log in again.");
  }
  if (err instanceof JsonWebTokenError) {
    return send(401, "Invalid or missing token.");
  }

  const status = resolveStatus(err);
  const message: string =
    typeof err?.message === "string" && err.message ? err.message : "Internal server error";

  if (status >= 500) {
    console.error(`❌ ${req.method} ${req.originalUrl} →`, err);
    // Don't leak database / internal details to clients in production.
    return send(status, isProd ? "Internal server error" : message);
  }

  return send(status, message);
}

/** 404 for unknown routes (mount after all routers, before errorHandler). */
export function notFoundHandler(req: Request, res: Response) {
  res.status(404).json({
    success: false,
    error: `Route not found: ${req.method} ${req.originalUrl}`,
    message: "Not found",
  });
}
