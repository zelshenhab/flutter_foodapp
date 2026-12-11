import { useEffect, useState } from "react";
import { api } from "../api";
import { useT } from "../i18n";
import { ErrorBox, Field, Icon, Loading, Spinner, Toggle, useAsync, useToast } from "../ui";

interface AppSettings {
  maintenanceMode: boolean; maintenanceMessage: string; announcement: string;
  supportEmail: string; supportPhone: string; restaurantEmail: string; businessHours: string;
  notifyAdmins: boolean; testMode: boolean;
  /** Minutes shown after payment ("ready in about …"); 0 = hidden. */
  prepMinutes: number;
}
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
        <LoyaltyCard />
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
      // Only send the prep time when it changed (older databases may not have it yet).
      const { prepMinutes, ...rest } = f;
      const body = data && prepMinutes === data.prepMinutes ? rest : f;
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
            <Field label={t("settings.hours")} full><input className="input" value={f.businessHours} onChange={(e) => set("businessHours", e.target.value)} placeholder="10:00–22:00" /></Field>
            <Field label={t("settings.prep")} hint={t("settings.prepHint")} full>
              <input className="input num" type="number" min={0} max={240} step={5} value={f.prepMinutes ?? 0} onChange={(e) => set("prepMinutes", Math.max(0, Math.min(240, Math.round(Number(e.target.value) || 0))))} />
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
