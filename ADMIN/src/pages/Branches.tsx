import { useState } from "react";
import { api, Branch } from "../api";
import { useT } from "../i18n";
import { Chip, Empty, ErrorBox, Field, Icon, Modal, Spinner, Toggle, useAsync, useConfirm, useToast } from "../ui";

export default function Branches() {
  const t = useT();
  const toast = useToast();
  const confirm = useConfirm();
  const [edit, setEdit] = useState<Partial<Branch> | null>(null);
  const { data, setData, error, loading, reload } = useAsync(() => api.get<{ data: Branch[] }>("/admin/branches").then((r) => r.data), []);

  const toggle = async (b: Branch, isActive: boolean) => {
    setData((xs) => xs && xs.map((x) => (x.id === b.id ? { ...x, isActive } : x)));
    try {
      await api.patch(`/admin/branches/${b.id}`, { isActive });
      toast.ok(t("savedLive"));
    } catch (e) {
      setData((xs) => xs && xs.map((x) => (x.id === b.id ? b : x)));
      toast.err(e);
    }
  };

  const remove = async (b: Branch) => {
    if (!(await confirm({ title: t("branches.delete", { name: b.name }), text: t("branches.deleteHint"), ok: t("delete"), danger: true }))) return;
    try {
      await api.del(`/admin/branches/${b.id}`);
      setData((xs) => xs && xs.filter((x) => x.id !== b.id));
      toast.ok(t("deleted"));
    } catch (e) {
      toast.err(e);
    }
  };

  return (
    <div className="page">
      <div className="page-head">
        <div><h1>{t("nav.branches")}</h1><div className="sub">{t("branches.sub")}</div></div>
        <div className="grow" />
        <button className="btn primary" onClick={() => setEdit({ isActive: true, city: "Казань", position: data?.length ?? 0 })}><Icon name="plus" size={16} />{t("branches.add")}</button>
      </div>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}
      {loading && !data ? (
        <div className="items">{Array.from({ length: 3 }, (_, i) => <div key={i} className="skeleton" style={{ height: 150 }} />)}</div>
      ) : data?.length ? (
        <div className="items" style={{ gridTemplateColumns: "repeat(auto-fill, minmax(280px, 1fr))" }}>
          {data.map((b, i) => (
            <div key={b.id} className={`card item-card ${b.isActive ? "" : "off"}`} style={{ animationDelay: `${i * 40}ms` }}>
              <div className="body" style={{ gap: 10 }}>
                <div className="row" style={{ flexWrap: "nowrap" }}>
                  <span className="kpi" style={{ padding: 0 }}><span className="icon" style={{ width: 36, height: 36, borderRadius: 10, display: "grid", placeItems: "center", background: "var(--accent-soft)", color: "var(--accent)" }}><Icon name="branch" /></span></span>
                  <div style={{ minWidth: 0, flex: 1 }}>
                    <div className="title">{b.name}</div>
                    <div className="muted small">{[b.street, b.city].filter(Boolean).join(", ")}</div>
                  </div>
                </div>
                {(b.phone || b.hours) && <div className="small muted">{[b.phone, b.hours].filter(Boolean).join(" · ")}</div>}
                {!b.isActive && <div><Chip color="var(--error)">{t("branches.hidden")}</Chip></div>}
              </div>
              <div className="foot">
                <Toggle checked={b.isActive} onChange={(v) => toggle(b, v)} label={<span className="small">{t("menu.inApp")}</span>} />
                <div style={{ flex: 1 }} />
                <button className="btn ghost icon sm" onClick={() => setEdit(b)} aria-label={t("edit")}><Icon name="edit" size={15} /></button>
                <button className="btn ghost icon sm danger" onClick={() => remove(b)} aria-label={t("delete")}><Icon name="trash" size={15} /></button>
              </div>
            </div>
          ))}
        </div>
      ) : (
        <div className="card"><Empty icon="branch" text={t("branches.empty")} /></div>
      )}
      {edit && <BranchModal branch={edit} onClose={() => setEdit(null)} onSaved={() => { setEdit(null); reload(true); }} />}
    </div>
  );
}

function BranchModal({ branch, onClose, onSaved }: { branch: Partial<Branch>; onClose: () => void; onSaved: () => void }) {
  const t = useT();
  const toast = useToast();
  const [f, setF] = useState<Partial<Branch>>(branch);
  const [busy, setBusy] = useState(false);
  const set = <K extends keyof Branch>(k: K, v: Branch[K]) => setF((x) => ({ ...x, [k]: v }));
  const valid = !!f.name?.trim() && !!f.street?.trim();

  const save = async () => {
    setBusy(true);
    const body = { name: f.name, street: f.street, city: f.city || null, phone: f.phone || null, hours: f.hours || null, isActive: !!f.isActive, position: Number(f.position ?? 0) };
    try {
      if (branch.id) await api.patch(`/admin/branches/${branch.id}`, body);
      else await api.post("/admin/branches", body);
      toast.ok(t("savedLive"));
      onSaved();
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  return (
    <Modal title={branch.id ? t("branches.edit") : t("branches.add")} onClose={onClose}
      footer={<><button className="btn" onClick={onClose}>{t("cancel")}</button><button className="btn primary" disabled={busy || !valid} onClick={save}>{busy ? <Spinner /> : t("save")}</button></>}>
      <div className="form-grid">
        <Field label={t("name")} full><input className="input" autoFocus value={f.name ?? ""} onChange={(e) => set("name", e.target.value)} placeholder="ТЦ …" /></Field>
        <Field label={t("branches.street")}><input className="input" value={f.street ?? ""} onChange={(e) => set("street", e.target.value)} /></Field>
        <Field label={t("branches.city")}><input className="input" value={f.city ?? ""} onChange={(e) => set("city", e.target.value)} /></Field>
        <Field label={t("phone")} hint={t("optional")}><input className="input" value={f.phone ?? ""} onChange={(e) => set("phone", e.target.value)} /></Field>
        <Field label={t("branches.hours")} hint={t("optional")}><input className="input" value={f.hours ?? ""} onChange={(e) => set("hours", e.target.value)} placeholder="10:00–22:00" /></Field>
        <Field label={t("branches.order")} hint={t("branches.orderHint")}><input className="input" type="number" value={f.position ?? 0} onChange={(e) => set("position", Number(e.target.value))} /></Field>
        <div className="full"><Toggle checked={!!f.isActive} onChange={(v) => set("isActive", v)} label={t("menu.inApp")} /></div>
      </div>
    </Modal>
  );
}
