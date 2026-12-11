"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.appRouter = void 0;
const express_1 = require("express");
const settings_1 = require("../../../dashboard/modules/settings");
const branches_1 = require("../../../dashboard/modules/branches");
exports.appRouter = (0, express_1.Router)();
/**
 * Everything the app needs to mirror the admin dashboard, in one call.
 * The app fetches it on start, on resume and every minute while open.
 */
exports.appRouter.get("/config", async (_req, res) => {
    const [settings, branches] = await Promise.all([(0, settings_1.getAppSettings)(), (0, branches_1.listBranches)(true)]);
    res.set("Cache-Control", "no-store");
    res.json({
        maintenanceMode: settings.maintenanceMode,
        maintenanceMessage: settings.maintenanceMessage,
        announcement: settings.announcement,
        supportEmail: settings.supportEmail,
        supportPhone: settings.supportPhone,
        businessHours: settings.businessHours,
        prepMinutes: Number(settings.prepMinutes) || 0,
        branches: branches.map((b) => ({
            id: b.code,
            name: b.name,
            street: b.street,
            city: b.city,
            phone: b.phone,
            hours: b.hours,
            openTime: b.openTime ?? null,
            closeTime: b.closeTime ?? null,
            ...(0, branches_1.branchOpenState)(b),
        })),
    });
});
//# sourceMappingURL=app.routes.js.map