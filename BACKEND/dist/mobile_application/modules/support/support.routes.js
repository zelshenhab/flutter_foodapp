"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.supportRouter = void 0;
const express_1 = require("express");
const support_controller_1 = require("./support.controller");
exports.supportRouter = (0, express_1.Router)();
exports.supportRouter.post("/tickets", support_controller_1.createTicket);
exports.supportRouter.get("/tickets", support_controller_1.listMyTickets);
exports.supportRouter.post("/tickets/:id/messages", support_controller_1.addMyMessage);
//# sourceMappingURL=support.routes.js.map