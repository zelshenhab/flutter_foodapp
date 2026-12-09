export const API_URL = (import.meta.env.VITE_API_URL as string | undefined)?.replace(/\/$/, "") || "https://adam-eve-ebon.vercel.app/api";

const ACCESS = "admin_access";
const REFRESH = "admin_refresh";

export class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

export const session = {
  get access() { return localStorage.getItem(ACCESS); },
  get refresh() { return localStorage.getItem(REFRESH); },
  save(access: string, refresh: string) {
    localStorage.setItem(ACCESS, access);
    localStorage.setItem(REFRESH, refresh);
  },
  clear() {
    localStorage.removeItem(ACCESS);
    localStorage.removeItem(REFRESH);
  },
};

let onLoggedOut: () => void = () => {};
export function setLogoutHandler(fn: () => void) { onLoggedOut = fn; }

let refreshing: Promise<boolean> | null = null;

/** Single-flight token refresh shared by every request that got a 401. */
function refreshSession(): Promise<boolean> {
  if (!refreshing) {
    refreshing = (async () => {
      const refreshToken = session.refresh;
      if (!refreshToken) return false;
      try {
        const r = await fetch(`${API_URL}/auth/refresh`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refreshToken }),
        });
        if (!r.ok) return false;
        const d = await r.json();
        session.save(d.accessToken, d.refreshToken);
        return true;
      } catch {
        return false;
      }
    })().finally(() => setTimeout(() => (refreshing = null), 0));
  }
  return refreshing;
}

async function request<T>(method: string, path: string, body?: unknown, retry = true): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method,
      headers: {
        ...(body !== undefined ? { "Content-Type": "application/json" } : {}),
        ...(session.access ? { Authorization: `Bearer ${session.access}` } : {}),
      },
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError(0, "network");
  }

  if (res.status === 401 && retry && !path.startsWith("/admin/auth/")) {
    if (await refreshSession()) return request<T>(method, path, body, false);
    session.clear();
    onLoggedOut();
  }

  const text = await res.text();
  let data: any = null;
  try { data = text ? JSON.parse(text) : null; } catch { /* not JSON */ }

  if (!res.ok) {
    throw new ApiError(res.status, data?.error || data?.message || res.statusText || "Error");
  }
  return data as T;
}

export const api = {
  get: <T = any>(p: string) => request<T>("GET", p),
  post: <T = any>(p: string, b?: unknown) => request<T>("POST", p, b ?? {}),
  put: <T = any>(p: string, b?: unknown) => request<T>("PUT", p, b ?? {}),
  patch: <T = any>(p: string, b?: unknown) => request<T>("PATCH", p, b ?? {}),
  del: <T = any>(p: string) => request<T>("DELETE", p),
};

export function qs(params: Record<string, string | number | boolean | undefined | null>) {
  const s = new URLSearchParams();
  for (const [k, v] of Object.entries(params)) if (v !== undefined && v !== null && v !== "") s.set(k, String(v));
  const out = s.toString();
  return out ? `?${out}` : "";
}

/** Shrinks a photo in the browser (max 1400px, JPEG) before upload. */
export async function uploadImage(file: File): Promise<string> {
  const bitmap = await createImageBitmap(file);
  const scale = Math.min(1, 1400 / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(bitmap.width * scale);
  canvas.height = Math.round(bitmap.height * scale);
  canvas.getContext("2d")!.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  const dataUrl = canvas.toDataURL("image/jpeg", 0.85);
  const { url } = await api.post<{ url: string }>("/admin/uploads/image", {
    contentType: "image/jpeg",
    data: dataUrl.split(",")[1],
  });
  return url;
}

/** Image URLs in the DB are either full URLs or Flutter asset paths ("assets/images/…"). */
export function imageSrc(url?: string | null) {
  if (!url) return null;
  if (/^https?:\/\//.test(url)) return url;
  return "/" + url.replace(/^\/+/, "");
}

// ---------- types ----------
export type OrderStatus = "pending" | "preparing" | "ready" | "completed" | "cancelled";
export interface OrderItem { id: number; menuItemId: number; titleSnap: string; unitPrice: number; quantity: number; lineTotal: number; optionsSnap?: any }
export interface Order {
  id: number; userId: number; status: OrderStatus; paymentMethod: string; paymentStatus?: string;
  subtotal: number; discount: number; deliveryFee: number; total: number; pointsUsed?: number;
  addressSnapshot?: any; promoCode?: string | null; notes?: string | null; createdAt: string;
  User?: { id: number; email: string; name?: string | null; avatarUrl?: string | null } | null;
  OrderItem?: OrderItem[];
}
export interface Category { id: number; title: string; slug: string; position: number; itemCount?: number; activeCount?: number }
export interface MenuItem {
  id: number; categoryId: number; title: string; slug: string; description?: string | null; imageUrl?: string | null;
  basePrice: number; isActive: boolean; isPopular: boolean; iikoProductId?: string | null;
}
export interface Promo {
  id: number; code: string; title: string; description?: string | null; type: "percent" | "fixed"; value: number;
  validFrom?: string | null; validTo?: string | null; minSubtotal?: number | null; active: boolean; usedCount?: number;
}
export interface User {
  id: number; email: string; name?: string | null; avatarUrl?: string | null; role?: string | null; blocked?: boolean | null;
  createdAt?: string | null; lastActiveAt?: string | null; loyaltyPoints?: number | null; totalPointsEarned?: number | null; totalPointsRedeemed?: number | null;
}
export interface Branch { id: number; code: string; name: string; street: string; city?: string | null; phone?: string | null; hours?: string | null; isActive: boolean; position: number }
export interface Ticket {
  id: number; userId?: number | null; email?: string | null; name?: string | null; topic: string; orderId?: string | null;
  status: "open" | "closed"; createdAt: string; updatedAt: string;
  messages: { sender: "user" | "admin"; message: string; createdAt: string; author?: string }[];
}
export interface Paged<T> { data: T[]; pagination: { total: number; page: number; limit: number; totalPages: number } }
