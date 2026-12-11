"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.DEFAULT_APP_SETTINGS = exports.settingsRouter = void 0;
exports.getAppSettings = getAppSettings;
exports.getLoyaltySettings = getLoyaltySettings;
const express_1 = require("express");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
const util_1 = require("../util");
exports.settingsRouter = (0, express_1.Router)();
/* ---------------- APP SETTINGS (admin_settings, single row id=1) ---------------- */
exports.DEFAULT_APP_SETTINGS = {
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
const col = (k) => k.toLowerCase();
async function getAppSettings() {
    const { data, error } = await supabase_1.supabase.from("admin_settings").select("*").eq("id", 1).maybeSingle();
    if (error && !(0, util_1.isMissingTable)(error))
        throw error;
    const out = { ...exports.DEFAULT_APP_SETTINGS };
    for (const k of Object.keys(exports.DEFAULT_APP_SETTINGS)) {
        const v = data?.[col(k)] ?? data?.[k];
        // Empty contacts fall back to the defaults (same rule as the app).
        if (v === undefined || v === null || ((k === "supportEmail" || k === "supportPhone") && v === ""))
            continue;
        out[k] = v;
    }
    return out;
}
exports.settingsRouter.get("/app", async (_req, res) => {
    res.json({ data: await getAppSettings() });
});
exports.settingsRouter.put("/app", async (req, res) => {
    const b = req.body || {};
    const patch = (0, util_1.compact)({
        maintenanceMode: (0, util_1.bool)(b.maintenanceMode, "Maintenance mode"),
        maintenanceMessage: (0, util_1.str)(b.maintenanceMessage, "Maintenance message", { max: 500 }) ?? (b.maintenanceMessage === undefined ? undefined : ""),
        supportEmail: (0, util_1.str)(b.supportEmail, "Support email", { max: 120 }) ?? (b.supportEmail === undefined ? undefined : ""),
        supportPhone: (0, util_1.str)(b.supportPhone, "Support phone", { max: 40 }) ?? (b.supportPhone === undefined ? undefined : ""),
        restaurantEmail: (0, util_1.str)(b.restaurantEmail, "Restaurant email", { max: 120 }) ?? (b.restaurantEmail === undefined ? undefined : ""),
        businessHours: (0, util_1.str)(b.businessHours, "Business hours", { max: 200 }) ?? (b.businessHours === undefined ? undefined : ""),
        announcement: (0, util_1.str)(b.announcement, "Announcement", { max: 300 }) ?? (b.announcement === undefined ? undefined : ""),
        notifyAdmins: (0, util_1.bool)(b.notifyAdmins, "Notify admins"),
        testMode: (0, util_1.bool)(b.testMode, "Test mode"),
    });
    const prepMinutes = (0, util_1.numField)(b.prepMinutes, "Preparation time", { int: true, min: 0, max: 240 });
    const { prepMinutes: _p, ...merged } = { ...(await getAppSettings()), ...patch };
    const row = Object.fromEntries(Object.entries(merged).map(([k, v]) => [col(k), v]));
    await (0, util_1.run)(supabase_1.supabase.from("admin_settings").upsert({ id: 1, ...row }, { onConflict: "id" }), "settings");
    // Saved on its own: a database without this newer column (migration 003)
    // still saves every other setting.
    if (prepMinutes !== undefined && prepMinutes !== null) {
        await (0, util_1.run)(supabase_1.supabase.from("admin_settings").update({ prepminutes: prepMinutes }).eq("id", 1), "settings");
    }
    res.json({ data: await getAppSettings() });
});
/* ---------------- LOYALTY (LoyaltySettings, single row; lower-case columns) ---------------- */
async function getLoyaltySettings() {
    const { data } = await supabase_1.supabase.from("LoyaltySettings").select("*").limit(1).maybeSingle();
    return {
        id: data?.id ?? null,
        pointsPerThousand: Number(data?.pointsperthousand ?? 50),
        minRedeemPoints: Number(data?.minredeempoints ?? 100),
        maxRedeemPercent: Number(data?.maxredeempercent ?? 30),
        welcomeBonus: Number(data?.welcomebonus ?? 100),
    };
}
exports.settingsRouter.get("/loyalty", async (_req, res) => {
    res.json({ data: await getLoyaltySettings() });
});
exports.settingsRouter.put("/loyalty", async (req, res) => {
    const b = req.body || {};
    const row = (0, util_1.compact)({
        pointsperthousand: (0, util_1.numField)(b.pointsPerThousand, "Points per 1000", { min: 0, max: 1000, int: true }) ?? undefined,
        minredeempoints: (0, util_1.numField)(b.minRedeemPoints, "Minimum points to redeem", { min: 0, int: true }) ?? undefined,
        maxredeempercent: (0, util_1.numField)(b.maxRedeemPercent, "Max % of order", { min: 0, max: 100 }) ?? undefined,
        welcomebonus: (0, util_1.numField)(b.welcomeBonus, "Welcome bonus", { min: 0, max: 100000, int: true }) ?? undefined,
    });
    if (Object.keys(row).length === 0)
        throw new errorHandler_1.HttpError(400, "Nothing to update");
    const current = await getLoyaltySettings();
    const q = current.id
        ? supabase_1.supabase.from("LoyaltySettings").update(row).eq("id", current.id)
        : supabase_1.supabase.from("LoyaltySettings").insert(row);
    await (0, util_1.run)(q, "loyalty settings");
    res.json({ data: await getLoyaltySettings() });
});
//# sourceMappingURL=settings.js.map