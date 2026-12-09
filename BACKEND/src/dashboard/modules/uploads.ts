import express, { Router } from "express";
import { randomBytes } from "crypto";
import { supabase } from "../../core/config/supabase";
import { HttpError } from "../../core/middlewares/errorHandler";

export const uploadsRouter = Router();

const BUCKET = "menu-images";
const TYPES: Record<string, string> = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };
const MAX_BYTES = 3 * 1024 * 1024;

let bucketReady = false;
async function ensureBucket() {
  if (bucketReady) return;
  const { data } = await supabase.storage.getBucket(BUCKET);
  if (!data) {
    const { error } = await supabase.storage.createBucket(BUCKET, { public: true });
    if (error && !/already exists/i.test(error.message)) throw error;
  }
  bucketReady = true;
}

/**
 * Body: { contentType: "image/jpeg", data: "<base64>" }.
 * The dashboard shrinks photos before sending (Vercel caps bodies at ~4.5 MB).
 */
uploadsRouter.post("/image", express.json({ limit: "5mb" }), async (req, res) => {
  const contentType = String(req.body?.contentType ?? "");
  const ext = TYPES[contentType];
  if (!ext) throw new HttpError(400, "Only JPG, PNG or WEBP images");

  const raw = String(req.body?.data ?? "").replace(/^data:[^,]+,/, "");
  const bytes = Buffer.from(raw, "base64");
  if (bytes.length === 0) throw new HttpError(400, "Empty image");
  if (bytes.length > MAX_BYTES) throw new HttpError(413, "Image is larger than 3 MB");

  await ensureBucket();
  const path = `items/${Date.now()}-${randomBytes(4).toString("hex")}.${ext}`;
  const { error } = await supabase.storage.from(BUCKET).upload(path, bytes, {
    contentType,
    cacheControl: "31536000",
    upsert: false,
  });
  if (error) throw error;

  const { data } = supabase.storage.from(BUCKET).getPublicUrl(path);
  res.status(201).json({ url: data.publicUrl });
});
