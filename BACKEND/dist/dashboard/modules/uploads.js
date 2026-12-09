"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.uploadsRouter = void 0;
const express_1 = __importStar(require("express"));
const crypto_1 = require("crypto");
const supabase_1 = require("../../core/config/supabase");
const errorHandler_1 = require("../../core/middlewares/errorHandler");
exports.uploadsRouter = (0, express_1.Router)();
const BUCKET = "menu-images";
const TYPES = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };
const MAX_BYTES = 3 * 1024 * 1024;
let bucketReady = false;
async function ensureBucket() {
    if (bucketReady)
        return;
    const { data } = await supabase_1.supabase.storage.getBucket(BUCKET);
    if (!data) {
        const { error } = await supabase_1.supabase.storage.createBucket(BUCKET, { public: true });
        if (error && !/already exists/i.test(error.message))
            throw error;
    }
    bucketReady = true;
}
/**
 * Body: { contentType: "image/jpeg", data: "<base64>" }.
 * The dashboard shrinks photos before sending (Vercel caps bodies at ~4.5 MB).
 */
exports.uploadsRouter.post("/image", express_1.default.json({ limit: "5mb" }), async (req, res) => {
    const contentType = String(req.body?.contentType ?? "");
    const ext = TYPES[contentType];
    if (!ext)
        throw new errorHandler_1.HttpError(400, "Only JPG, PNG or WEBP images");
    const raw = String(req.body?.data ?? "").replace(/^data:[^,]+,/, "");
    const bytes = Buffer.from(raw, "base64");
    if (bytes.length === 0)
        throw new errorHandler_1.HttpError(400, "Empty image");
    if (bytes.length > MAX_BYTES)
        throw new errorHandler_1.HttpError(413, "Image is larger than 3 MB");
    await ensureBucket();
    const path = `items/${Date.now()}-${(0, crypto_1.randomBytes)(4).toString("hex")}.${ext}`;
    const { error } = await supabase_1.supabase.storage.from(BUCKET).upload(path, bytes, {
        contentType,
        cacheControl: "31536000",
        upsert: false,
    });
    if (error)
        throw error;
    const { data } = supabase_1.supabase.storage.from(BUCKET).getPublicUrl(path);
    res.status(201).json({ url: data.publicUrl });
});
//# sourceMappingURL=uploads.js.map