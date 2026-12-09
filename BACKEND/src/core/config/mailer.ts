import sgMail from "@sendgrid/mail";
import nodemailer from "nodemailer";

/** Generic e-mail sender using the same provider as the OTP emails (EMAIL_PROVIDER). */
export async function sendEmail(params: { to: string; subject: string; text: string }) {
  const provider = process.env.EMAIL_PROVIDER || "sendgrid";
  const html = `<div style="font-family: Arial, sans-serif; white-space: pre-wrap;">${escapeHtml(params.text)}</div>`;

  if (provider === "smtp") {
    const { SMTP_USER, SMTP_PASS, SMTP_FROM } = process.env;
    if (!SMTP_USER || !SMTP_PASS || !SMTP_FROM) throw new Error("SMTP credentials not configured");
    const transporter = nodemailer.createTransport({ service: "gmail", auth: { user: SMTP_USER, pass: SMTP_PASS } });
    await transporter.sendMail({ from: `"Adam&Eva" <${SMTP_FROM}>`, to: params.to, subject: params.subject, text: params.text, html });
    return;
  }

  const apiKey = process.env.SENDGRID_API_KEY;
  const from = process.env.SENDGRID_FROM_EMAIL;
  if (!apiKey || !from) throw new Error("SendGrid is not configured");
  sgMail.setApiKey(apiKey);
  await sgMail.send({ to: params.to, from, subject: params.subject, text: params.text, html });
}

function escapeHtml(s: string) {
  return s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);
}
