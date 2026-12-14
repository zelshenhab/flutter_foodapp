import { useEffect, useState } from "react";
import { api } from "../api";
import { useT } from "../i18n";
import { ErrorBox, Field, Icon, Loading, Spinner, Toggle, useAsync, useConfirm, useToast } from "../ui";

interface AppSettings {
  maintenanceMode: boolean; maintenanceMessage: string; announcement: string;
  supportEmail: string; supportPhone: string; restaurantEmail: string; businessHours: string;
  notifyAdmins: boolean; testMode: boolean;
  /** Minutes shown after payment ("ready in about …"); 0 = hidden. */
  prepMinutes: number;
  /** Smallest order in ₽ (0 = none), app versions below minAppVersion must update. */
  minOrder: number; minAppVersion: string;
  /** Last message sent to all customers (empty = none showing). */
  broadcastId: number; broadcastTitle: string; broadcastBody: string;
}

/** The newest version in the stores (FRONTEND/pubspec.yaml). */
const LATEST_APP_VERSION = "1.2.1";
interface Loyalty { pointsPerThousand: number; minRedeemPoints: number; maxRedeemPercent: number; welcomeBonus: number }

export default function Settings() {
  const t = useT();
  return (
    <div className="page">
      <div className="page-head">
        <div><h1>{t("nav.settings")}</h1><div className="sub">{t("settings.sub")}</div></div>
      </div>
      <div className="grid" style={{ gridTemplateColumns: "repeat(auto-fit, minmax(340px, 1fr))", alignItems: "start" }}>
        <AppCard />
        <div style={{ display: "grid", gap: 16 }}>
          <BroadcastCard />
          <LoyaltyCard />
        </div>
      </div>
    </div>
  );
}

function useForm<T>(data: T | null) {
  const [f, setF] = useState<T | null>(data);
  useEffect(() => setF(data), [data]);
  const dirty = JSON.stringify(f) !== JSON.stringify(data);
  return { f, setF, dirty };
}

function AppCard() {
  const t = useT();
  const toast = useToast();
  const { data, setData, error, loading, reload } = useAsync(() => api.get<{ data: AppSettings }>("/admin/settings/app").then((r) => r.data), []);
  const { f, setF, dirty } = useForm(data);
  const [busy, setBusy] = useState(false);
  const set = <K extends keyof AppSettings>(k: K, v: AppSettings[K]) => setF((x) => x && { ...x, [k]: v });

  const save = async () => {
    if (!f) return;
    setBusy(true);
    try {
      // Newer settings are sent only when changed (older databases may not
      // have those columns yet, and everything else must still save).
      const body: Record<string, unknown> = { ...f };
      for (const k of ["prepMinutes", "minOrder", "minAppVersion", "broadcastId", "broadcastTitle", "broadcastBody"] as const) {
        if (data && f[k] === data[k]) delete body[k];
      }
      delete body.broadcastId; delete body.broadcastTitle; delete body.broadcastBody;
      const r = await api.put<{ data: AppSettings }>("/admin/settings/app", body);
      setData(r.data);
      toast.ok(t("savedLive"));
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="card card-pad" style={{ display: "grid", gap: 16 }}>
      <h3 style={{ margin: 0 }}><Icon name="settings" size={16} /> {t("settings.app")}</h3>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : loading || !f ? <Loading /> : (
        <>
          <div className="card card-pad" style={{ background: f.maintenanceMode ? "var(--error-soft)" : "var(--surface)", borderColor: f.maintenanceMode ? "var(--error)" : undefined, display: "grid", gap: 12, transition: "background .3s" }}>
            <Toggle checked={f.maintenanceMode} onChange={(v) => set("maintenanceMode", v)} label={<b>{t("settings.maintenance")}</b>} />
            <div className="small muted">{t("settings.maintenanceHint")}</div>
            <Field label={t("settings.maintenanceMsg")}>
              <textarea className="textarea" style={{ minHeight: 60 }} value={f.maintenanceMessage} onChange={(e) => set("maintenanceMessage", e.target.value)} placeholder={t("settings.maintenancePh")} />
            </Field>
          </div>
          <Field label={t("settings.announcement")} hint={t("settings.announcementHint")}>
            <input className="input" value={f.announcement} onChange={(e) => set("announcement", e.target.value)} maxLength={300} />
          </Field>
          <div className="form-grid">
            <Field label={t("settings.supportEmail")}><input className="input" type="email" value={f.supportEmail} onChange={(e) => set("supportEmail", e.target.value)} /></Field>
            <Field label={t("settings.supportPhone")}><input className="input" value={f.supportPhone} onChange={(e) => set("supportPhone", e.target.value)} /></Field>
            <div className="full note" style={{ margin: 0, background: "var(--surface)" }}>
              <Icon name="clock" size={14} />
              <span>{t("settings.hoursMoved")} <button className="linkish" onClick={() => (location.hash = "/branches")}>{t("nav.branches")} →</button></span>
            </div>
            <Field label={t("settings.prep")} hint={t("settings.prepHint")}>
              <input className="input num" type="number" min={0} max={240} step={5} value={f.prepMinutes ?? 0} onChange={(e) => set("prepMinutes", Math.max(0, Math.min(240, Math.round(Number(e.target.value) || 0))))} />
            </Field>
            <Field label={t("settings.minOrder")} hint={t("settings.minOrderHint")}>
              <input className="input num" type="number" min={0} step={100} value={f.minOrder ?? 0} onChange={(e) => set("minOrder", Math.max(0, Math.round(Number(e.target.value) || 0)))} />
            </Field>
            <Field label={t("settings.minVersion")} hint={t("settings.minVersionHint", { v: LATEST_APP_VERSION })} full>
              <div className="row" style={{ flexWrap: "nowrap" }}>
                <input className="input" value={f.minAppVersion ?? ""} placeholder={t("settings.minVersionPh")} onChange={(e) => set("minAppVersion", e.target.value.replace(/[^\d.]/g, ""))} />
                {f.minAppVersion !== LATEST_APP_VERSION && (
                  <button className="btn" onClick={() => set("minAppVersion", LATEST_APP_VERSION)}>{t("settings.useLatest", { v: LATEST_APP_VERSION })}</button>
                )}
                {f.minAppVersion && <button className="btn ghost" onClick={() => set("minAppVersion", "")}>{t("settings.off")}</button>}
              </div>
            </Field>
          </div>
          <div className="row" style={{ justifyContent: "flex-end" }}>
            {dirty && <button className="btn ghost" onClick={() => setF(data)}>{t("reset")}</button>}
            <button className="btn primary" disabled={!dirty || busy} onClick={save}>{busy ? <Spinner /> : t("save")}</button>
          </div>
        </>
      )}
    </div>
  );
}

function LoyaltyCard() {
  const t = useT();
  const toast = useToast();
  const { data, setData, error, loading, reload } = useAsync(() => api.get<{ data: Loyalty }>("/admin/settings/loyalty").then((r) => r.data), []);
  const { f, setF, dirty } = useForm(data);
  const [busy, setBusy] = useState(false);
  const set = (k: keyof Loyalty, v: string) => setF((x) => x && { ...x, [k]: v === "" ? ("" as any) : Number(v) });

  const save = async () => {
    if (!f) return;
    setBusy(true);
    try {
      const r = await api.put<{ data: Loyalty }>("/admin/settings/loyalty", f);
      setData(r.data);
      toast.ok(t("savedLive"));
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="card card-pad" style={{ display: "grid", gap: 16 }}>
      <h3 style={{ margin: 0 }}><Icon name="loyalty" size={16} /> {t("settings.loyalty")}</h3>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : loading || !f ? <Loading /> : (
        <>
          <div className="form-grid">
            <Field label={t("loyalty.perThousand")} hint={t("loyalty.perThousandHint", { n: f.pointsPerThousand || 0 })}>
              <input className="input" type="number" min={0} value={f.pointsPerThousand} onChange={(e) => set("pointsPerThousand", e.target.value)} />
            </Field>
            <Field label={t("loyalty.welcome")} hint={t("loyalty.welcomeHint")}>
              <input className="input" type="number" min={0} value={f.welcomeBonus} onChange={(e) => set("welcomeBonus", e.target.value)} />
            </Field>
            <Field label={t("loyalty.minRedeem")}>
              <input className="input" type="number" min={0} value={f.minRedeemPoints} onChange={(e) => set("minRedeemPoints", e.target.value)} />
            </Field>
            <Field label={t("loyalty.maxPercent")}>
              <input className="input" type="number" min={0} max={100} value={f.maxRedeemPercent} onChange={(e) => set("maxRedeemPercent", e.target.value)} />
            </Field>
          </div>
          <div className="row" style={{ justifyContent: "flex-end" }}>
            {dirty && <button className="btn ghost" onClick={() => setF(data)}>{t("reset")}</button>}
            <button className="btn primary" disabled={!dirty || busy} onClick={save}>{busy ? <Spinner /> : t("save")}</button>
          </div>
        </>
      )}
    </div>
  );
}

/** Message to every customer: shown once in the app, next time they open it. */
function BroadcastCard() {
  const t = useT();
  const toast = useToast();
  const confirm = useConfirm();
  const { data, setData } = useAsync(() => api.get<{ data: AppSettings }>("/admin/settings/app").then((r) => r.data), []);
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [busy, setBusy] = useState(false);
  const showing = !!(data?.broadcastTitle || data?.broadcastBody);

  const send = async () => {
    if (!(await confirm({ title: t("broadcast.confirm"), text: `${title.trim()}\n\n${body.trim()}`, ok: t("broadcast.send") }))) return;
    setBusy(true);
    try {
      const r = await api.post<{ data: AppSettings }>("/admin/settings/broadcast", { title: title.trim(), body: body.trim() });
      setData(r.data);
      setTitle("");
      setBody("");
      toast.ok(t("broadcast.sent"));
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  const stop = async () => {
    setBusy(true);
    try {
      const r = await api.del<{ data: AppSettings }>("/admin/settings/broadcast");
      setData(r.data);
      toast.ok(t("broadcast.stopped"));
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="card card-pad" style={{ display: "grid", gap: 12 }}>
      <h3 style={{ margin: 0 }}><Icon name="bell" size={16} /> {t("broadcast.title")}</h3>
      <div className="small muted">{t("broadcast.hint")}</div>
      {showing && data && (
        <div className="card card-pad" style={{ background: "var(--accent-soft)", borderColor: "var(--accent)", display: "grid", gap: 6 }}>
          <div className="small muted">{t("broadcast.current")}</div>
          {data.broadcastTitle && <b>{data.broadcastTitle}</b>}
          {data.broadcastBody && <div style={{ whiteSpace: "pre-wrap" }}>{data.broadcastBody}</div>}
          <button className="btn sm" style={{ justifySelf: "start" }} disabled={busy} onClick={stop}>{t("broadcast.stop")}</button>
        </div>
      )}
      <Field label={t("broadcast.msgTitle")}>
        <input className="input" maxLength={80} value={title} placeholder={t("broadcast.titlePh")} onChange={(e) => setTitle(e.target.value)} />
      </Field>
      <Field label={t("broadcast.msgBody")} hint={`${body.length}/500`}>
        <textarea className="textarea" maxLength={500} style={{ minHeight: 80 }} value={body} placeholder={t("broadcast.bodyPh")} onChange={(e) => setBody(e.target.value)} />
      </Field>
      <div className="row" style={{ justifyContent: "flex-end" }}>
        <button className="btn primary" disabled={busy || !title.trim() || !body.trim()} onClick={send}>{busy ? <Spinner /> : <Icon name="send" size={16} />}{t("broadcast.send")}</button>
      </div>
    </div>
  );
}
