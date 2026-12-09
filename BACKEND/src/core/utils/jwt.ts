import jwt, { TokenExpiredError, JsonWebTokenError } from "jsonwebtoken";

if (!process.env.JWT_SECRET) {
  // A missing secret means anyone could forge tokens with the default value.
  console.error("🚨 JWT_SECRET is not set — using an insecure default. Set it in the environment!");
}
const JWT_SECRET = process.env.JWT_SECRET || "changeme";
const ACCESS_TTL = "1h";   // 1 hour
const REFRESH_TTL = "180d"; // 180 days
const DEVICE_TTL = "180d"; // trusted-device token
// Separate secret so a device token can never be used as an access token.
const DEVICE_SECRET = `${JWT_SECRET}:trusted-device`;

/**
 * Signs a short-lived access token
 */
export function signAccess(payload: object): string {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: ACCESS_TTL });
}

/**
 * Signs a long-lived refresh token
 */
export function signRefresh(payload: object): string {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: REFRESH_TTL });
}

/**
 * Signs a "trusted device" token: lets this phone log back in to the same
 * account without an OTP. Signed with its own secret.
 */
export function signDevice(payload: { id: number; email: string }): string {
  return jwt.sign({ ...payload, typ: "device" }, DEVICE_SECRET, { expiresIn: DEVICE_TTL });
}

export function verifyDevice(
  token: string
): { id: number; email: string } | null {
  try {
    const p = jwt.verify(token, DEVICE_SECRET) as any;
    if (p?.typ !== "device" || !p.id || !p.email) return null;
    return { id: p.id, email: p.email };
  } catch {
    return null;
  }
}

/**
 * Verifies a token safely — never throws.
 * Returns an object describing validity and expiration.
 */
export function verifyTokenSafe<T = any>(
  token: string
): { valid: boolean; expired?: boolean; payload?: T } {
  try {
    const payload = jwt.verify(token, JWT_SECRET) as T;
    return { valid: true, payload };
  } catch (error) {
    if (error instanceof TokenExpiredError) {
      console.warn("⚠️ Token expired at:", error.expiredAt);
      return { valid: false, expired: true };
    }
    if (error instanceof JsonWebTokenError) {
      console.warn("⚠️ Invalid token:", error.message);
      return { valid: false };
    }
    console.error("Unexpected JWT error:", error);
    return { valid: false };
  }
}

/**
 * Strict verify (original behavior). Throws if invalid/expired.
 * You can keep this for internal trusted calls if needed.
 */
export function verifyToken<T = any>(token: string): T {
  return jwt.verify(token, JWT_SECRET) as T;
}
