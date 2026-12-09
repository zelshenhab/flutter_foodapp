import { Request, Response, NextFunction } from "express";
import * as svc from "./auth.service";
import { verifyTokenSafe } from "../../../core/utils/jwt";

export async function requestOtp(req: Request, res: Response, next: NextFunction) {
  try {
    const { email } = req.body || {};

    if (!email) {
      return res.status(400).json({ message: "email is required" });
    }

    const data = await svc.requestOtp(email);
    return res.status(200).json(data);

  } catch (err: any) {
    console.error("❌ requestOtp error:", err);
    return next(err);
  }
}

export async function verifyOtp(req: Request, res: Response, next: NextFunction) {
  try {
    const { email, requestId, code } = req.body || {};

    if (!email || !requestId || !code) {
      return res
        .status(400)
        .json({ message: "email, requestId, code are required" });
    }

    // Capture device info for security
    const userAgent = req.headers["user-agent"];
    const ipAddress = req.ip || req.socket.remoteAddress;

    const data = await svc.verifyOtp(email, requestId, code, userAgent, ipAddress);
    return res.status(200).json(data);

  } catch (err: any) {
    console.error("❌ verifyOtp error:", err);
    return next(err);
  }
}

export async function deviceLogin(req: Request, res: Response, next: NextFunction) {
  try {
    const { email, deviceToken } = req.body || {};

    if (!email || !deviceToken) {
      return res
        .status(400)
        .json({ message: "email and deviceToken are required" });
    }

    const userAgent = req.headers["user-agent"];
    const ipAddress = req.ip || req.socket.remoteAddress;

    const data = await svc.deviceLogin(email, deviceToken, userAgent, ipAddress);
    return res.status(200).json(data);
  } catch (err: any) {
    return next(err);
  }
}

export async function getMe(req: Request, res: Response, next: NextFunction) {
  try {
    const header = req.headers.authorization || "";
    const token = header.startsWith("Bearer ") ? header.slice(7) : null;

    if (!token) {
      return res.status(401).json({ message: "Unauthorized" });
    }

    const { valid, expired, payload } =
      verifyTokenSafe<{ id: number }>(token);

    if (!valid) {
      return res.status(401).json({
        message: expired ? "Token expired" : "Invalid token",
      });
    }

    const user = await svc.me(payload!.id);
    return res.status(200).json({ user });

  } catch (err: any) {
    console.error("❌ getMe error:", err);
    return next(err);
  }
}

export async function postRefresh(req: Request, res: Response, next: NextFunction) {
  try {
    const { refreshToken } = req.body || {};

    if (!refreshToken) {
      return res
        .status(400)
        .json({ message: "refreshToken is required" });
    }

    // Capture device info
    const userAgent = req.headers["user-agent"];
    const ipAddress = req.ip || req.socket.remoteAddress;

    const data = await svc.refresh(refreshToken, userAgent, ipAddress);
    return res.status(200).json(data);

  } catch (err: any) {
    console.error("❌ refresh error:", err);
    return next(err);
  }
}

export async function logout(req: Request, res: Response, next: NextFunction) {
  try {
    const { refreshToken } = req.body || {};

    if (!refreshToken) {
      return res.status(400).json({ message: "refreshToken required" });
    }

    const data = await svc.logout(refreshToken);

    return res.status(200).json(data);

  } catch (err: any) {
    console.error("❌ logout error:", err);
    return next(err);
  }
}


export async function deleteAccount(req: Request, res: Response, next: NextFunction) {
  try {
    const header = req.headers.authorization || "";
    const token = header.startsWith("Bearer ") ? header.slice(7) : null;

    if (!token) {
      return res.status(401).json({ message: "Unauthorized" });
    }

    const { valid, payload } =
      verifyTokenSafe<{ id: number }>(token);

    if (!valid) {
      return res.status(401).json({ message: "Invalid token" });
    }

    const data = await svc.deleteAccount(payload!.id);

    return res.status(200).json(data);

  } catch (err: any) {
    console.error("❌ deleteAccount error:", err);
    return next(err);
  }
}