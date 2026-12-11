import { Router } from "express";
import { addMyMessage, createTicket, listMyTickets } from "./support.controller";

export const supportRouter = Router();
supportRouter.post("/tickets", createTicket);
supportRouter.get("/tickets", listMyTickets);
supportRouter.post("/tickets/:id/messages", addMyMessage);
