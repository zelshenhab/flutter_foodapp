import { Router } from "express";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";
import { bool, compact, isMissingTable, numField, run, str } from "../util";

export const settingsRouter = Router();

/* ---------------- APP SETTINGS (admin_settings, single row id=1) ---------------- */

export const DEFAULT_APP_SETTINGS = {
  maintenanceMode: false,
  maintenanceMessage: "",
  supportEmail: "adam.nd.evee@gmail.com", // what the app showed before it was editable
  supportPhone: "+7 (987) 291-33-66",
  restaurantEmail: "",
  businessHours: "",
  announcement: "",
  notifyAdmins: true,
  testMode: false,
  /** Typical preparation time shown after payment; 0 = don't show a time. */
  prepMinutes: 0,
  /** Smallest order (₽, before discounts); 0 = no minimum. (migration 005) */
  minOrder: 0,
  /** App versions below this must update, e.g. "1.2.1"; "" = off. (005) */
  minAppVersion: "",
  /** Message to every customer: the app shows it once per new id. (005) */
  broadcastId: 0,
  broadcastTitle: "",
  broadcastBody: "",
};

/** Settings added after the first table version: saved one by one, so a
 *  database without the newer columns still saves everything else. */
const NEWER = ["prepMinutes", "minOrder", "minAppVersion", "broadcastId", "broadcastTitle", "broadcastBody"];

const MIGRATION_005 =
  "Run BACKEND/supabase/migrations/005_dashboard_v2.sql in Supabase → SQL editor to use this setting.";

async function saveNewer(values: Record<string, unknown>) {
  const row = Object.fromEntries(
    Object.entries(values).filter(([, v]) => v !== undefined && v !== null).map(([k, v]) => [col(k), v])
  );
  if (Object.keys(row).length === 0) return;
  const { error } = await supabase.from("admin_settings").update(row).eq("id", 1);
  if (error) {
    if (isMissingTable(error)) throw new HttpError(503, MIGRATION_005);
    throw error;
  }
}

/** admin_settings columns are lower-case (supportemail…); the API uses camelCase. */
const col = (k: string) => k.toLowerCase();

export async function getAppSettings() {
  const { data, error } = await supabase.from("admin_settings").select("*").eq("id", 1).maybeSingle();
  if (error && !isMissingTable(error)) throw error;
  const out: Record<string, any> = { ...DEFAULT_APP_SETTINGS };
  for (const k of Object.keys(DEFAULT_APP_SETTINGS)) {
    const v = data?.[col(k)] ?? data?.[k];
    // Empty contacts fall back to the defaults (same rule as the app).
    if (v === undefined || v === null || ((k === "supportEmail" || k === "supportPhone") && v === "")) continue;
    out[k] = v;
  }
  return out as typeof DEFAULT_APP_SETTINGS;
}

settingsRouter.get("/app", async (_req, res) => {
  res.json({ data: await getAppSettings() });
});

settingsRouter.put("/app", async (req, res) => {
  const b = req.body || {};
  const patch = compact({
    maintenanceMode: bool(b.maintenanceMode, "Maintenance mode"),
    maintenanceMessage: str(b.maintenanceMessage, "Maintenance message", { max: 500 }) ?? (b.maintenanceMessage === undefined ? undefined : ""),
    supportEmail: str(b.supportEmail, "Support email", { max: 120 }) ?? (b.supportEmail === undefined ? undefined : ""),
    supportPhone: str(b.supportPhone, "Support phone", { max: 40 }) ?? (b.supportPhone === undefined ? undefined : ""),
    restaurantEmail: str(b.restaurantEmail, "Restaurant email", { max: 120 }) ?? (b.restaurantEmail === undefined ? undefined : ""),
    businessHours: str(b.businessHours, "Business hours", { max: 200 }) ?? (b.businessHours === undefined ? undefined : ""),
    announcement: str(b.announcement, "Announcement", { max: 300 }) ?? (b.announcement === undefined ? undefined : ""),
    notifyAdmins: bool(b.notifyAdmins, "Notify admins"),
    testMode: bool(b.testMode, "Test mode"),
  });
  const prepMinutes = numField(b.prepMinutes, "Preparation time", { int: true, min: 0, max: 240 });
  const minOrder = numField(b.minOrder, "Minimum order", { int: true, min: 0, max: 1_000_000 });
  const minAppVersion = b.minAppVersion === undefined ? undefined : String(b.minAppVersion ?? "").trim();
  if (minAppVersion && !/^\d+(\.\d+){0,2}$/.test(minAppVersion)) {
    throw new HttpError(400, "Version must look like 1.2.1");
  }
  const merged: Record<string, any> = { ...(await getAppSettings()), ...patch };
  for (const k of NEWER) delete merged[k];
  const row = Object.fromEntries(Object.entries(merged).map(([k, v]) => [col(k), v]));
  await run(supabase.from("admin_settings").upsert({ id: 1, ...row }, { onConflict: "id" }), "settings");
  await saveNewer({ prepMinutes, minOrder, minAppVersion });
  res.json({ data: await getAppSettings() });
});

/** Sends a message to every customer: the app shows it once (new id). */
settingsRouter.post("/broadcast", async (req, res) => {
  const title = str(req.body?.title, "Title", { required: true, max: 80 }) as string;
  const body = str(req.body?.body, "Message", { required: true, max: 500 }) as string;
  const current = await getAppSettings();
  await saveNewer({ broadcastId: Number(current.broadcastId || 0) + 1, broadcastTitle: title, broadcastBody: body });
  res.json({ data: await getAppSettings() });
});

/** Stops showing the last message to customers who haven't seen it yet. */
settingsRouter.delete("/broadcast", async (_req, res) => {
  await saveNewer({ broadcastTitle: "", broadcastBody: "" });
  res.json({ data: await getAppSettings() });
});

/* ---------------- LOYALTY (LoyaltySettings, single row; lower-case columns) ---------------- */

export async function getLoyaltySettings() {
  const { data } = await supabase.from("LoyaltySettings").select("*").limit(1).maybeSingle();
  return {
    id: data?.id ?? null,
    pointsPerThousand: Number(data?.pointsperthousand ?? 50),
    minRedeemPoints: Number(data?.minredeempoints ?? 100),
    maxRedeemPercent: Number(data?.maxredeempercent ?? 30),
    welcomeBonus: Number(data?.welcomebonus ?? 100),
  };
}

settingsRouter.get("/loyalty", async (_req, res) => {
  res.json({ data: await getLoyaltySettings() });
});

settingsRouter.put("/loyalty", async (req, res) => {
  const b = req.body || {};
  const row = compact({
    pointsperthousand: numField(b.pointsPerThousand, "Points per 1000", { min: 0, max: 1000, int: true }) ?? undefined,
    minredeempoints: numField(b.minRedeemPoints, "Minimum points to redeem", { min: 0, int: true }) ?? undefined,
    maxredeempercent: numField(b.maxRedeemPercent, "Max % of order", { min: 0, max: 100 }) ?? undefined,
    welcomebonus: numField(b.welcomeBonus, "Welcome bonus", { min: 0, max: 100000, int: true }) ?? undefined,
  });
  if (Object.keys(row).length === 0) throw new HttpError(400, "Nothing to update");

  const current = await getLoyaltySettings();
  const q = current.id
    ? supabase.from("LoyaltySettings").update(row).eq("id", current.id)
    : supabase.from("LoyaltySettings").insert(row);
  await run(q, "loyalty settings");
  res.json({ data: await getLoyaltySettings() });
});
