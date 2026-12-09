import { Request, Response, NextFunction } from "express";
import { verifyTokenSafe } from "../utils/jwt";

/**
 * Requires a valid `Authorization: Bearer <access token>` header.
 * Uses the same secret as the token signer (core/utils/jwt), so tokens issued
 * by /auth/otp/verify and /auth/refresh are always accepted here.
 */
export function requireAuth(req: Request, res: Response, next: NextFunction) {
  const authHeader = req.headers.authorization || "";
  const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";

  if (!token) {
    return res.status(401).json({ success: false, error: "No token provided", message: "Unauthorized" });
  }

  const { valid, expired, payload } = verifyTokenSafe<{ id: number }>(token);

  if (!valid || !payload) {
    const message = expired ? "Token expired" : "Invalid token";
    return res.status(401).json({ success: false, error: message, message });
  }

  (req as any).user = payload;
  next();
}
