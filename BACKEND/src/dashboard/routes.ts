import { Router } from "express";
import { menuRouter } from "./modules/menu";
import { ordersRouter } from "./modules/orders";
import { usersRouter } from "./modules/users";
import { promosRouter } from "./modules/promos";
import { settingsRouter } from "./modules/settings";
import { branchesRouter } from "./modules/branches";
import { supportRouter } from "./modules/support";
import { uploadsRouter } from "./modules/uploads";
import { analyticsRouter } from "./modules/analytics";

export const adminRouter = Router();

// No login: the dashboard is open to anyone who has its link (owner's choice).

adminRouter.use("/analytics", analyticsRouter);
adminRouter.use("/orders", ordersRouter);
adminRouter.use("/menu", menuRouter);
adminRouter.use("/users", usersRouter);
adminRouter.use("/promos", promosRouter);
adminRouter.use("/branches", branchesRouter);
adminRouter.use("/support", supportRouter);
adminRouter.use("/settings", settingsRouter);
adminRouter.use("/uploads", uploadsRouter);
