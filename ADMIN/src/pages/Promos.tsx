import { useState } from "react";
import { api, Promo } from "../api";
import { date, fromLocalInput, money, toLocalInput } from "../format";
import { useLang, useT } from "../i18n";
import { Chip, Empty, ErrorBox, Field, Icon, Modal, Seg, Spinner, Toggle, useAsync, useConfirm, useToast } from "../ui";

function promoState(p: Promo): "active" | "off" | "scheduled" | "expired" | "usedUp" {
  const now = Date.now();
  // Past its end date: "expired" even though the server already switched it off.
  if (p.validTo && new Date(p.validTo).getTime() < now) return "expired";
  if (!p.active) return "off";
  if (p.usageLimit && (p.usedCount ?? 0) >= p.usageLimit) return "usedUp";
  if (p.validFrom && new Date(p.validFrom).getTime() > now) return "scheduled";
  return "active";
}
const STATE_COLOR = { active: "var(--success)", off: "var(--muted)", scheduled: "var(--accent)", expired: "var(--error)", usedUp: "var(--warning)" };

export default function Promos() {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const confirm = useConfirm();
  const [edit, setEdit] = useState<Partial<Promo> | null>(null);
  const { data, setData, error, loading, reload } = useAsync(() => api.get<{ data: Promo[] }>("/admin/promos").then((r) => r.data), []);

  const toggle = async (p: Promo, active: boolean) => {
    setData((xs) => xs && xs.map((x) => (x.id === p.id ? { ...x, active } : x)));
    try {
      await api.patch(`/admin/promos/${p.id}`, { active });
      toast.ok(t("savedLive"));
    } catch (e) {
      setData((xs) => xs && xs.map((x) => (x.id === p.id ? p : x)));
      toast.err(e);
    }
  };

  const remove = async (p: Promo) => {
    if (!(await confirm({ title: t("promos.delete", { code: p.code }), ok: t("delete"), danger: true }))) return;
    try {
      await api.del(`/admin/promos/${p.id}`);
      setData((xs) => xs && xs.filter((x) => x.id !== p.id));
      toast.ok(t("deleted"));
    } catch (e) {
      toast.err(e);
    }
  };

  return (
    <div className="page">
      <div className="page-head">
        <div><h1>{t("nav.promos")}</h1><div className="sub">{t("promos.sub")}</div></div>
        <div className="grow" />
        <button className="btn primary" onClick={() => setEdit({ type: "percent", active: true })}><Icon name="plus" size={16} />{t("promos.add")}</button>
      </div>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}
      <div className="card">
        {loading && !data ? (
          <div style={{ padding: 14, display: "grid", gap: 10 }}>{Array.from({ length: 4 }, (_, i) => <div key={i} className="skeleton" style={{ height: 44 }} />)}</div>
        ) : data?.length ? (
          <div className="table-wrap">
            <table>
              <thead><tr><th>{t("promos.code")}</th><th>{t("title")}</th><th>{t("promos.discount")}</th><th className="hide-sm">{t("promos.min")}</th><th className="hide-sm">{t("promos.period")}</th><th className="hide-sm">{t("promos.used")}</th><th className="hide-md">{t("promos.revenue")}</th><th>{t("status")}</th><th /></tr></thead>
              <tbody>
                {data.map((p) => {
                  const st = promoState(p);
                  return (
                    <tr key={p.id}>
                      <td><code className="chip" style={{ ["--c" as any]: "var(--accent)", fontFamily: "ui-monospace, monospace" }}>{p.code}</code></td>
                      <td>
                        <div className="strong">{p.title}</div>
                        {p.description && <div className="muted small ellipsis" style={{ maxWidth: 260 }}>{p.description}</div>}
                        {p.firstOrderOnly && <div style={{ marginTop: 4 }}><Chip color="var(--accent)">{t("promos.firstOnly")}</Chip></div>}
                      </td>
                      <td className="num strong">{p.type === "percent" ? `${p.value}%` : money(p.value, lang)}</td>
                      <td className="hide-sm num">{p.minSubtotal ? money(p.minSubtotal, lang) : "—"}</td>
                      <td className="hide-sm small muted">{p.validFrom || p.validTo ? `${date(p.validFrom, lang)} → ${date(p.validTo, lang)}` : t("promos.always")}</td>
                      <td className="hide-sm num nowrap">
                        <span className="strong">{p.usedCount ?? 0}</span>
                        {p.usageLimit ? <span className="muted"> / {p.usageLimit}</span> : null}
                        {p.usageLimit ? (
                          <div className="bar thin" style={{ marginTop: 6, width: 70 }}>
                            <div style={{ width: `${Math.min(100, ((p.usedCount ?? 0) / p.usageLimit) * 100)}%`, background: "var(--accent)" }} />
                          </div>
                        ) : null}
                      </td>
                      <td className="hide-md num nowrap">
                        {p.usedCount ? (
                          <>
                            <div className="strong">{money(p.revenue ?? 0, lang)}</div>
                            <div className="muted small">−{money(p.discountTotal ?? 0, lang)}</div>
                          </>
                        ) : <span className="muted">—</span>}
                      </td>
                      <td><div className="row" style={{ flexWrap: "nowrap" }}><Toggle checked={p.active} disabled={st === "expired"} onChange={(v) => toggle(p, v)} /><Chip color={STATE_COLOR[st]}>{t(`promos.state.${st}`)}</Chip></div></td>
                      <td>
                        <div className="row" style={{ flexWrap: "nowrap", gap: 2 }}>
                          <button className="btn ghost icon sm" onClick={() => setEdit(p)} aria-label={t("edit")}><Icon name="edit" size={15} /></button>
                          <button className="btn ghost icon sm danger" onClick={() => remove(p)} aria-label={t("delete")}><Icon name="trash" size={15} /></button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : (
          <Empty icon="promo" text={t("promos.empty")} action={<button className="btn primary" onClick={() => setEdit({ type: "percent", active: true })}>{t("promos.add")}</button>} />
        )}
      </div>
      {edit && <PromoModal promo={edit} onClose={() => setEdit(null)} onSaved={() => { setEdit(null); reload(true); }} />}
    </div>
  );
}

function PromoModal({ promo, onClose, onSaved }: { promo: Partial<Promo>; onClose: () => void; onSaved: () => void }) {
  const t = useT();
  const toast = useToast();
  const [f, setF] = useState<Partial<Promo>>(promo);
  const [busy, setBusy] = useState(false);
  const set = <K extends keyof Promo>(k: K, v: Promo[K]) => setF((x) => ({ ...x, [k]: v }));
  const valid = !!f.code?.trim() && !!f.title?.trim() && !!f.description?.trim() && Number(f.value) > 0 && !(f.type === "percent" && Number(f.value) > 100);
  /** A ready-made description from the discount and its conditions (in Russian — the app's main language). */
  const suggest = () => {
    const amount = f.type === "fixed" ? `${Number(f.value || 0).toLocaleString("ru-RU")} ₽` : `${Number(f.value || 0)}%`;
    const parts = [`Скидка ${amount} на весь заказ`];
    if (Number(f.minSubtotal) > 0) parts.push(`от ${Number(f.minSubtotal).toLocaleString("ru-RU")} ₽`);
    let text = parts.join(" ");
    if (f.firstOrderOnly) text += " — только на первый заказ";
    if (f.validTo) text += `. Действует до ${new Date(f.validTo).toLocaleDateString("ru-RU", { day: "numeric", month: "long" })}`;
    set("description", text + ".");
  };

  const save = async () => {
    setBusy(true);
    const body = {
      code: f.code, title: f.title, description: f.description || null, type: f.type, value: Number(f.value),
      minSubtotal: f.minSubtotal === undefined || f.minSubtotal === null || String(f.minSubtotal) === "" ? null : Number(f.minSubtotal),
      validFrom: f.validFrom || null, validTo: f.validTo || null, active: !!f.active,
      usageLimit: f.usageLimit === undefined || f.usageLimit === null || String(f.usageLimit) === "" ? null : Number(f.usageLimit),
      firstOrderOnly: !!f.firstOrderOnly,
    };
    try {
      if (promo.id) await api.patch(`/admin/promos/${promo.id}`, body);
      else await api.post("/admin/promos", body);
      toast.ok(t("savedLive"));
      onSaved();
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Modal title={promo.id ? t("promos.edit") : t("promos.add")} onClose={onClose}
      footer={<><button className="btn" onClick={onClose}>{t("cancel")}</button><button className="btn primary" disabled={busy || !valid} onClick={save}>{busy ? <Spinner /> : t("save")}</button></>}>
      <div className="form-grid">
        <Field label={t("promos.code")} hint={t("promos.codeHint")}>
          <input className="input" autoFocus style={{ textTransform: "uppercase", fontFamily: "ui-monospace, monospace" }} value={f.code ?? ""} onChange={(e) => set("code", e.target.value.toUpperCase().replace(/\s/g, ""))} />
        </Field>
        <Field label={t("title")}><input className="input" value={f.title ?? ""} onChange={(e) => set("title", e.target.value)} /></Field>
        <Field label={<>{t("description")} <span style={{ color: "var(--error)" }}>*</span></>} hint={t("promos.descHint")} full>
          <textarea className="textarea" style={{ minHeight: 70 }} placeholder={t("promos.descPlaceholder")} value={f.description ?? ""} onChange={(e) => set("description", e.target.value)} />
          <button type="button" className="btn ghost sm" style={{ justifySelf: "start", marginTop: 6 }} onClick={suggest} disabled={!(Number(f.value) > 0)}>
            <Icon name="star" size={14} /> {t("promos.descSuggest")}
          </button>
        </Field>
        <div className="field">
          <span>{t("promos.type")}</span>
          <Seg value={f.type ?? "percent"} onChange={(v) => set("type", v)} options={[{ value: "percent", label: t("promos.percent") }, { value: "fixed", label: t("promos.fixed") }]} />
        </div>
        <Field label={f.type === "fixed" ? t("promos.amountRub") : t("promos.amountPct")}>
          <input className="input" type="number" min={0} max={f.type === "percent" ? 100 : undefined} value={f.value ?? ""} onChange={(e) => set("value", e.target.value === "" ? (undefined as any) : Number(e.target.value))} />
        </Field>
        <Field label={t("promos.min")} hint={t("optional")}>
          <input className="input" type="number" min={0} value={f.minSubtotal ?? ""} onChange={(e) => set("minSubtotal", e.target.value === "" ? null : Number(e.target.value))} />
        </Field>
        <Field label={t("promos.limit")} hint={t("promos.limitHint")}>
          <input className="input" type="number" min={0} step={1} value={f.usageLimit ?? ""} onChange={(e) => set("usageLimit", e.target.value === "" ? null : Math.max(0, Math.floor(Number(e.target.value))))} />
        </Field>
        <Field label={t("promos.from")} hint={t("optional")}>
          <input className="input" type="datetime-local" value={toLocalInput(f.validFrom)} onChange={(e) => set("validFrom", fromLocalInput(e.target.value))} />
        </Field>
        <Field label={t("promos.to")} hint={t("optional")}>
          <input className="input" type="datetime-local" value={toLocalInput(f.validTo)} onChange={(e) => set("validTo", fromLocalInput(e.target.value))} />
        </Field>
        <div className="full" style={{ display: "grid", gap: 6 }}>
          <Toggle checked={!!f.firstOrderOnly} onChange={(v) => set("firstOrderOnly", v)} label={t("promos.firstOnlyLabel")} />
          <span className="hint" style={{ paddingInlineStart: 50 }}>{t("promos.onceHint")}</span>
        </div>
        <div className="full"><Toggle checked={!!f.active} onChange={(v) => set("active", v)} label={t("promos.activeLabel")} /></div>
      </div>
    </Modal>
  );
}
