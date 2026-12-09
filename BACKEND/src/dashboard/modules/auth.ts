import { Request, Response, NextFunction, Router } from "express";
import { supabase } from "../../core/config/supabase";
import { verifyTokenSafe } from "../../core/utils/jwt";
import { HttpError } from "../../core/middlewares/errorHandler";
import * as authSvc from "../../mobile_application/modules/auth/auth.service";

export const ADMIN_ROLES = ["admin", "manager"];

/** Emails allowed in even if their role isn't set yet (bootstrap the first admin). */
function envAdmins(): string[] {
  return (process.env.ADMIN_EMAILS || "")
    .split(",")
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
}

async function findUserByEmail(email: string) {
  const { data } = await supabase
    .from("User")
    .select("id, email, name, role, blocked")
    // ilike = case-insensitive; escape the LIKE wildcards so input can't match others.
    .ilike("email", email.replace(/[\\%_]/g, "\\$&"))
    .maybeSingle();
  return data;
}

function isAdminUser(user: { email: string; role?: string | null; blocked?: boolean | null } | null, email?: string) {
  if (user?.blocked) return false;
  if (user && ADMIN_ROLES.includes(String(user.role ?? ""))) return true;
  const e = (user?.email ?? email ?? "").toLowerCase();
  return envAdmins().includes(e);
}

/** Protects every /api/admin route except /auth/*. */
export async function requireAdmin(req: Request, _res: Response, next: NextFunction) {
  const header = req.headers.authorization || "";
  const token = header.startsWith("Bearer ") ? header.slice(7).trim() : "";
  if (!token) throw new HttpError(401, "Unauthorized");

  const { valid, expired, payload } = verifyTokenSafe<{ id: number }>(token);
  if (!valid || !payload?.id) throw new HttpError(401, expired ? "Token expired" : "Invalid token");

  const { data: user } = await supabase
    .from("User")
    .select("id, email, name, role, blocked")
    .eq("id", payload.id)
    .maybeSingle();

  if (!user || !isAdminUser(user)) throw new HttpError(403, "Admin access only");
  (req as any).admin = user;
  next();
}

export const adminAuthRouter = Router();

adminAuthRouter.post("/request", async (req, res) => {
  const email = String(req.body?.email ?? "").trim().toLowerCase();
  if (!email) throw new HttpError(400, "email is required");

  const user = await findUserByEmail(email);
  if (!isAdminUser(user, email)) throw new HttpError(403, "This email doesn't have admin access");

  const data = await authSvc.requestOtp(user?.email ?? email);
  res.json(data);
});

adminAuthRouter.post("/verify", async (req, res) => {
  const email = String(req.body?.email ?? "").trim().toLowerCase();
  const { requestId, code } = req.body || {};
  if (!email || !requestId || !code) throw new HttpError(400, "email, requestId and code are required");

  const existing = await findUserByEmail(email);
  if (!isAdminUser(existing, email)) throw new HttpError(403, "This email doesn't have admin access");

  const result = await authSvc.verifyOtp(
    existing?.email ?? email,
    String(requestId),
    String(code),
    req.headers["user-agent"],
    req.ip
  );
  const { deviceToken: _ignored, ...session } = result as any;
  res.json(session);
});

adminAuthRouter.get("/me", requireAdmin, (req, res) => {
  res.json({ user: (req as any).admin });
});
