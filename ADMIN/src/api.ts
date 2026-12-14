export const API_URL = (import.meta.env.VITE_API_URL as string | undefined)?.replace(/\/$/, "") || "https://adam-eve-ebon.vercel.app/api";

export class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

async function request<T>(method: string, path: string, body?: unknown): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${API_URL}${path}`, {
      method,
      headers: body !== undefined ? { "Content-Type": "application/json" } : {},
      body: body !== undefined ? JSON.stringify(body) : undefined,
    });
  } catch {
    throw new ApiError(0, "network");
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
  /** Sold out until this time ("sold out today"); null = available. */
  soldOutUntil?: string | null;
  /** Order inside its category (drag & drop, migration 005). */
  position?: number | null;
}
export interface Promo {
  id: number; code: string; title: string; description?: string | null; type: "percent" | "fixed"; value: number;
  validFrom?: string | null; validTo?: string | null; minSubtotal?: number | null; active: boolean; usedCount?: number;
  /** Max uses in total (all customers); null/0 = no limit. */ usageLimit?: number | null;
  /** Only for a customer's first order (migration 005). */ firstOrderOnly?: boolean | null;
  /** Totals of the orders it was used on / discount given. */ revenue?: number; discountTotal?: number;
}
export interface User {
  id: number; email: string; name?: string | null; avatarUrl?: string | null; role?: string | null; blocked?: boolean | null;
  createdAt?: string | null; lastActiveAt?: string | null; loyaltyPoints?: number | null; totalPointsEarned?: number | null; totalPointsRedeemed?: number | null;
  /** Paid (or cash), not cancelled orders. */ ordersCount?: number; totalSpent?: number; lastOrderAt?: string | null;
}
export interface Branch { id: number; code: string; name: string; street: string; city?: string | null; phone?: string | null; hours?: string | null; isActive: boolean; position: number;
  /** 'HH:MM' Kazan time (migration 004). */ openTime?: string | null; closeTime?: string | null; closedUntil?: string | null;
  /** Computed by the server. */ openNow?: boolean; opensAt?: string | null; closesAt?: string | null }
export interface Ticket {
  id: number; userId?: number | null; email?: string | null; name?: string | null; topic: string; orderId?: string | null;
  status: "open" | "closed"; createdAt: string; updatedAt: string;
  messages: { sender: "user" | "admin"; message: string; createdAt: string; author?: string }[];
}
export interface Paged<T> { data: T[]; pagination: { total: number; page: number; limit: number; totalPages: number } }

/** True while the item is marked "sold out today". */
export const isSoldOut = (it: { soldOutUntil?: string | null }) =>
  !!it.soldOutUntil && new Date(it.soldOutUntil).getTime() > Date.now();

/** End of today in the dashboard's local time (when "sold out today" ends). */
export function endOfToday(): string {
  const d = new Date();
  d.setHours(23, 59, 59, 999);
  return d.toISOString();
}

/** "Not available until I turn it back on" is stored as a far-future date. */
export const UNTIL_REENABLED = "2100-01-01T00:00:00.000Z";

export type Availability = "yes" | "today" | "off";

export function availability(it: { soldOutUntil?: string | null }): Availability {
  if (!isSoldOut(it)) return "yes";
  return new Date(it.soldOutUntil!).getFullYear() >= 2100 ? "off" : "today";
}

export const soldOutUntilFor = (a: Availability): string | null =>
  a === "yes" ? null : a === "today" ? endOfToday() : UNTIL_REENABLED;
