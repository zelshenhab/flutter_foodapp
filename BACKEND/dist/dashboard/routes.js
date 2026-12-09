"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminRouter = void 0;
const express_1 = require("express");
const menu_1 = require("./modules/menu");
const orders_1 = require("./modules/orders");
const users_1 = require("./modules/users");
const promos_1 = require("./modules/promos");
const settings_1 = require("./modules/settings");
const branches_1 = require("./modules/branches");
const support_1 = require("./modules/support");
const uploads_1 = require("./modules/uploads");
const analytics_1 = require("./modules/analytics");
exports.adminRouter = (0, express_1.Router)();
// No login: the dashboard is open to anyone who has its link (owner's choice).
exports.adminRouter.use("/analytics", analytics_1.analyticsRouter);
exports.adminRouter.use("/orders", orders_1.ordersRouter);
exports.adminRouter.use("/menu", menu_1.menuRouter);
exports.adminRouter.use("/users", users_1.usersRouter);
exports.adminRouter.use("/promos", promos_1.promosRouter);
exports.adminRouter.use("/branches", branches_1.branchesRouter);
exports.adminRouter.use("/support", support_1.supportRouter);
exports.adminRouter.use("/settings", settings_1.settingsRouter);
exports.adminRouter.use("/uploads", uploads_1.uploadsRouter);
//# sourceMappingURL=routes.js.map