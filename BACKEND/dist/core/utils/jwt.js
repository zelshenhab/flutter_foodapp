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
exports.signAccess = signAccess;
exports.signRefresh = signRefresh;
exports.signDevice = signDevice;
exports.verifyDevice = verifyDevice;
exports.verifyTokenSafe = verifyTokenSafe;
exports.verifyToken = verifyToken;
const jsonwebtoken_1 = __importStar(require("jsonwebtoken"));
if (!process.env.JWT_SECRET) {
    // A missing secret means anyone could forge tokens with the default value.
    console.error("🚨 JWT_SECRET is not set — using an insecure default. Set it in the environment!");
}
const JWT_SECRET = process.env.JWT_SECRET || "changeme";
const ACCESS_TTL = "1h"; // 1 hour
const REFRESH_TTL = "180d"; // 180 days
const DEVICE_TTL = "180d"; // trusted-device token
// Separate secret so a device token can never be used as an access token.
const DEVICE_SECRET = `${JWT_SECRET}:trusted-device`;
/**
 * Signs a short-lived access token
 */
function signAccess(payload) {
    return jsonwebtoken_1.default.sign(payload, JWT_SECRET, { expiresIn: ACCESS_TTL });
}
/**
 * Signs a long-lived refresh token
 */
function signRefresh(payload) {
    return jsonwebtoken_1.default.sign(payload, JWT_SECRET, { expiresIn: REFRESH_TTL });
}
/**
 * Signs a "trusted device" token: lets this phone log back in to the same
 * account without an OTP. Signed with its own secret.
 */
function signDevice(payload) {
    return jsonwebtoken_1.default.sign({ ...payload, typ: "device" }, DEVICE_SECRET, { expiresIn: DEVICE_TTL });
}
function verifyDevice(token) {
    try {
        const p = jsonwebtoken_1.default.verify(token, DEVICE_SECRET);
        if (p?.typ !== "device" || !p.id || !p.email)
            return null;
        return { id: p.id, email: p.email };
    }
    catch {
        return null;
    }
}
/**
 * Verifies a token safely — never throws.
 * Returns an object describing validity and expiration.
 */
function verifyTokenSafe(token) {
    try {
        const payload = jsonwebtoken_1.default.verify(token, JWT_SECRET);
        return { valid: true, payload };
    }
    catch (error) {
        if (error instanceof jsonwebtoken_1.TokenExpiredError) {
            console.warn("⚠️ Token expired at:", error.expiredAt);
            return { valid: false, expired: true };
        }
        if (error instanceof jsonwebtoken_1.JsonWebTokenError) {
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
function verifyToken(token) {
    return jsonwebtoken_1.default.verify(token, JWT_SECRET);
}
//# sourceMappingURL=jwt.js.map