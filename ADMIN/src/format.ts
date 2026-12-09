import { Lang } from "./i18n";

// Arabic UI keeps Latin digits so prices/order numbers look the same as in the app.
const locale = (l: Lang) => (l === "ar" ? "ar-EG-u-nu-latn" : l === "en" ? "en-GB" : "ru-RU");

export function money(v: number | null | undefined, l: Lang) {
  return new Intl.NumberFormat(locale(l), { style: "currency", currency: "RUB", currencyDisplay: "narrowSymbol", maximumFractionDigits: 0 }).format(Number(v ?? 0));
}

export function num(v: number | null | undefined, l: Lang) {
  return new Intl.NumberFormat(locale(l)).format(Number(v ?? 0));
}

export function dateTime(v: string | null | undefined, l: Lang) {
  if (!v) return "—";
  return new Intl.DateTimeFormat(locale(l), { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" }).format(new Date(v));
}

export function date(v: string | null | undefined, l: Lang) {
  if (!v) return "—";
  return new Intl.DateTimeFormat(locale(l), { day: "2-digit", month: "short", year: "numeric" }).format(new Date(v));
}

/** "5 min ago" style, for live order lists. */
export function ago(v: string, l: Lang) {
  const s = Math.round((Date.now() - new Date(v).getTime()) / 1000);
  const rtf = new Intl.RelativeTimeFormat(locale(l), { numeric: "auto" });
  if (s < 60) return rtf.format(-s, "second");
  if (s < 3600) return rtf.format(-Math.round(s / 60), "minute");
  if (s < 86400) return rtf.format(-Math.round(s / 3600), "hour");
  return rtf.format(-Math.round(s / 86400), "day");
}

/** ISO string → value for <input type="datetime-local"> (local time). */
export function toLocalInput(v?: string | null) {
  if (!v) return "";
  const d = new Date(v);
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}
export function fromLocalInput(v: string) {
  return v ? new Date(v).toISOString() : null;
}
