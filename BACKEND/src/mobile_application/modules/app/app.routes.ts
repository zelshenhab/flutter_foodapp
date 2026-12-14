import { Router } from "express";
import { getAppSettings } from "../../../dashboard/modules/settings";
import { branchOpenState, listBranches } from "../../../dashboard/modules/branches";

export const appRouter = Router();

/** Yandex Maps search for the branch address (opens the app or the site). */
export function mapUrl(b: any) {
  const q = [b.city, b.street].filter(Boolean).join(", ");
  return q ? `https://yandex.ru/maps/?text=${encodeURIComponent(q)}` : null;
}

/**
 * Everything the app needs to mirror the admin dashboard, in one call.
 * The app fetches it on start, on resume and every minute while open.
 */
appRouter.get("/config", async (_req, res) => {
  const [settings, branches] = await Promise.all([getAppSettings(), listBranches(true)]);
  res.set("Cache-Control", "no-store");
  res.json({
    maintenanceMode: settings.maintenanceMode,
    maintenanceMessage: settings.maintenanceMessage,
    announcement: settings.announcement,
    supportEmail: settings.supportEmail,
    supportPhone: settings.supportPhone,
    businessHours: settings.businessHours,
    prepMinutes: Number(settings.prepMinutes) || 0,
    minOrder: Number(settings.minOrder) || 0,
    minAppVersion: settings.minAppVersion || "",
    broadcast:
      settings.broadcastTitle || settings.broadcastBody
        ? { id: Number(settings.broadcastId) || 0, title: settings.broadcastTitle, body: settings.broadcastBody }
        : null,
    branches: branches.map((b: any) => ({
      id: b.code,
      name: b.name,
      street: b.street,
      city: b.city,
      phone: b.phone,
      mapUrl: mapUrl(b),
      hours: b.hours,
      openTime: b.openTime ?? null,
      closeTime: b.closeTime ?? null,
      ...branchOpenState(b),
    })),
  });
});
