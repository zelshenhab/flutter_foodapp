import { Router } from "express";
import { getAppSettings } from "../../../dashboard/modules/settings";
import { branchOpenState, listBranches } from "../../../dashboard/modules/branches";

export const appRouter = Router();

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
    branches: branches.map((b: any) => ({
      id: b.code,
      name: b.name,
      street: b.street,
      city: b.city,
      phone: b.phone,
      hours: b.hours,
      openTime: b.openTime ?? null,
      closeTime: b.closeTime ?? null,
      ...branchOpenState(b),
    })),
  });
});
