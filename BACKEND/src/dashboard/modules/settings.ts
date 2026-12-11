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
};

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
  const { prepMinutes: _p, ...merged }: Record<string, any> = { ...(await getAppSettings()), ...patch };
  const row = Object.fromEntries(Object.entries(merged).map(([k, v]) => [col(k), v]));
  await run(supabase.from("admin_settings").upsert({ id: 1, ...row }, { onConflict: "id" }), "settings");
  // Saved on its own: a database without this newer column (migration 003)
  // still saves every other setting.
  if (prepMinutes !== undefined && prepMinutes !== null) {
    await run(supabase.from("admin_settings").update({ prepminutes: prepMinutes }).eq("id", 1), "settings");
  }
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
