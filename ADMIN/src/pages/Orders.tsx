import { useEffect, useRef, useState } from "react";
import { api, Branch, Order, OrderStatus, Paged, qs } from "../api";
import { ago, dateTime, money } from "../format";
import { useLang, useT } from "../i18n";
import { Avatar, Drawer, Empty, ErrorBox, Icon, SearchBox, Seg, STATUS_COLORS, StatusChip, useAsync, useDebounced, useToast } from "../ui";

const STATUSES: OrderStatus[] = ["pending", "preparing", "ready", "completed", "cancelled"];
// Stored capitalised by the payment flow ("Pending", "Paid", "Cancelled").
const PAY_STATUSES = ["Pending", "Paid", "Cancelled", "Failed", "Refunded"];
const payKey = (s?: string | null) => (s ?? "pending").toLowerCase();
/** What the kitchen normally does next. */
const NEXT: Partial<Record<OrderStatus, OrderStatus>> = { pending: "preparing", preparing: "ready", ready: "completed" };

/**
 * Which branch the customer is picking the order up from. The app sends the
 * branch code (and "Name, street" as text); older orders only have the text.
 */
type BranchInfo = { name: string; street?: string };
function branchOf(o: Order, branches: Branch[]): BranchInfo | null {
  const a = o.addressSnapshot;
  if (!a || typeof a !== "object") return null;
  const code = typeof a.branchId === "string" ? a.branchId : "";
  const byCode = code ? branches.find((b) => b.code === code) : undefined;
  if (byCode) return { name: byCode.name, street: byCode.street };
  const text = String(a.text || a.address || a.branch || "").trim();
  const byText = text ? branches.find((b) => text.startsWith(b.name) || text.includes(b.street)) : undefined;
  if (byText) return { name: byText.name, street: byText.street };
  // Saved with the order since the branch name is stored on it.
  if (a.branchName) return { name: String(a.branchName), street: a.branchStreet ? String(a.branchStreet) : undefined };
  if (code) return { name: code };
  return null;
}

function BranchChip({ info }: { info: BranchInfo | null }) {
  const t = useT();
  // Orders from app versions that didn't send the branch yet.
  if (!info) return <span className="muted small" title={t("orders.noBranchHint")}>{t("orders.noBranch")}</span>;
  return (
    <span className="chip" title={info.street} style={{ ["--c" as any]: "var(--accent)", maxWidth: 180 }}>
      <Icon name="branch" size={12} /><span className="ellipsis">{info.name}</span>
    </span>
  );
}

function beep() {
  try {
    const ctx = new AudioContext();
    [0, 0.18].forEach((d) => {
      const o = ctx.createOscillator();
      const g = ctx.createGain();
      o.frequency.value = 880;
      g.gain.setValueAtTime(0.0001, ctx.currentTime + d);
      g.gain.exponentialRampToValueAtTime(0.25, ctx.currentTime + d + 0.02);
      g.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + d + 0.15);
      o.connect(g).connect(ctx.destination);
      o.start(ctx.currentTime + d);
      o.stop(ctx.currentTime + d + 0.16);
    });
  } catch { /* audio blocked until the user interacts */ }
}

/** Active for longer than the server's limit → forgotten, not real work. */
const isStale = (o: Order, hours: number) =>
  ["pending", "preparing", "ready"].includes(o.status) && Date.now() - new Date(o.createdAt).getTime() > hours * 36e5;

/** 'YYYY-MM-DD' from a date input → start / end of that local day (ISO). */
const dayStart = (d: string) => (d ? new Date(`${d}T00:00:00`).toISOString() : "");
const dayEnd = (d: string) => (d ? new Date(`${d}T23:59:59.999`).toISOString() : "");

type OrdersPage = Paged<Order> & { activeCount: number; unpaidCount?: number; staleCount?: number; staleHours?: number };

export default function Orders() {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const [tab, setTab] = useState<string>("active");
  const [search, setSearch] = useState("");
  const [page, setPage] = useState(1);
  const [open, setOpen] = useState<Order | null>(null);
  const [sound, setSound] = useState(() => localStorage.getItem("orders_sound") !== "off");
  const [flash, setFlash] = useState<Set<number>>(new Set());
  const q = useDebounced(search);
  // Each shop's tablet can stay on its own branch (remembered on this device).
  const [branch, setBranchState] = useState(() => localStorage.getItem("orders_branch") ?? "");
  const setBranch = (v: string) => {
    localStorage.setItem("orders_branch", v);
    setBranchState(v);
  };
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const seen = useRef<{ view: string; ids: Set<number> }>({ view: "", ids: new Set() });
  // Branch names for the "Branch" column (codes are stored on the order).
  const [branches, setBranches] = useState<Branch[]>([]);
  useEffect(() => {
    api.get<{ data: Branch[] }>("/admin/branches").then((r) => setBranches(r.data ?? []), () => {});
  }, []);

  useEffect(() => setPage(1), [tab, q, branch, from, to]);

  // Opened from a customer's page: find that order and show its details.
  const wanted = useRef<number | null>(null);
  useEffect(() => {
    const id = Number(sessionStorage.getItem("orders_open"));
    sessionStorage.removeItem("orders_open");
    if (id > 0) {
      wanted.current = id;
      setBranchState(""); // this time only, the saved branch stays
      setTab("all");
      setSearch(String(id));
    }
  }, []);

  const { data, setData, error, loading, reload } = useAsync(
    () => api.get<OrdersPage>(
        `/admin/orders${qs({ status: tab === "all" || tab === "unpaid" ? "" : tab, unpaid: tab === "unpaid" ? "1" : "", search: q, branch, from: dayStart(from), to: dayEnd(to), page, limit: 25 })}`
      ),
    [tab, q, page, branch, from, to],
    { poll: 10000 }
  );

  // New-order detection → sound + toast + highlighted row.
  useEffect(() => {
    if (!data) return;
    if (wanted.current !== null) {
      const hit = data.data.find((o) => o.id === wanted.current);
      if (hit) {
        wanted.current = null;
        setOpen(hit);
      }
    }
    window.dispatchEvent(new CustomEvent("active-orders", { detail: data.activeCount }));
    // Orders appear here once they're paid, which can be in any id order, so
    // remember which ones we've already seen in this view instead of the max id.
    const view = `${tab}|${q}|${page}|${branch}|${from}|${to}`;
    const ids = data.data.map((o) => o.id);
    if (seen.current.view !== view) {
      seen.current = { view, ids: new Set(ids) };
    } else {
      const fresh = ids.filter((id) => !seen.current.ids.has(id));
      fresh.forEach((id) => seen.current.ids.add(id));
      if (fresh.length && tab !== "unpaid") {
        setFlash(new Set(fresh));
        toast.info(t("orders.new", { n: fresh.length }));
        if (sound) beep();
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [data]);

  const patch = async (o: Order, body: Partial<Pick<Order, "status" | "paymentStatus">>) => {
    const prev = data;
    // Optimistic: the row changes right away.
    setData((d) => d && { ...d, data: d.data.map((x) => (x.id === o.id ? { ...x, ...body } : x)) });
    if (open?.id === o.id) setOpen({ ...open, ...body });
    try {
      const r = await api.patch<{ data: Order; loyalty?: { pointsTakenBack: number; pointsRefunded: number } }>(`/admin/orders/${o.id}`, body);
      setData((d) => d && { ...d, data: d.data.map((x) => (x.id === o.id ? r.data : x)) });
      if (open?.id === o.id) setOpen(r.data);
      toast.ok(t("orders.updated", { id: o.id }));
      const l = r.loyalty;
      if (l && (l.pointsTakenBack || l.pointsRefunded)) {
        toast.info(t("orders.pointsReversed", { back: l.pointsTakenBack, refund: l.pointsRefunded }));
      }
      reload(true);
    } catch (e) {
      setData(prev);
      toast.err(e);
    }
  };

  const toggleSound = () => {
    localStorage.setItem("orders_sound", sound ? "off" : "on");
    setSound(!sound);
    if (!sound) beep();
  };

  return (
    <div className="page">
      <div className="page-head">
        <div>
          <h1>{t("nav.orders")}</h1>
          <div className="sub"><span className="live"><span className="dot" />{t("live")}</span></div>
        </div>
        <div className="grow" />
        <button className="btn icon" onClick={toggleSound} title={t(sound ? "orders.soundOn" : "orders.soundOff")}>
          <Icon name={sound ? "sound" : "mute"} size={16} />
        </button>
        <button className="btn icon" onClick={() => reload()} aria-label={t("refresh")}><Icon name="refresh" size={16} /></button>
      </div>

      <div className="row" style={{ marginBottom: 14 }}>
        <Seg value={tab} onChange={setTab} options={[{ value: "active", label: `${t("orders.active")}${data ? ` · ${data.activeCount}` : ""}` }, { value: "all", label: t("all") }, ...STATUSES.map((s) => ({ value: s, label: t(`status.${s}`) })), { value: "unpaid", label: `${t("orders.unpaid")}${data?.unpaidCount ? ` · ${data.unpaidCount}` : ""}` }]} />
        <SearchBox value={search} onChange={setSearch} placeholder={t("orders.search")} />
      </div>

      <div className="row filters" style={{ marginBottom: 14 }}>
        <label className="filter">
          <Icon name="branch" size={14} />
          <select className="select" value={branch} onChange={(e) => setBranch(e.target.value)} aria-label={t("orders.branch")}>
            <option value="">{t("orders.allBranches")}</option>
            {branches.map((b) => <option key={b.code} value={b.code}>{b.name}</option>)}
            <option value="none">{t("orders.noBranch")}</option>
          </select>
        </label>
        <label className="filter">
          <span className="muted small">{t("orders.from")}</span>
          <input className="input" type="date" value={from} max={to || undefined} onChange={(e) => setFrom(e.target.value)} />
        </label>
        <label className="filter">
          <span className="muted small">{t("orders.to")}</span>
          <input className="input" type="date" value={to} min={from || undefined} onChange={(e) => setTo(e.target.value)} />
        </label>
        {(branch || from || to) && (
          <button className="btn sm ghost" onClick={() => { setBranch(""); setFrom(""); setTo(""); }}>
            <Icon name="x" size={14} />{t("orders.clearFilters")}
          </button>
        )}
      </div>

      {tab === "active" && data?.staleCount ? (
        <p className="note warn">
          <Icon name="info" size={14} />
          {t("orders.staleHint", { n: data.staleCount, h: data.staleHours ?? 48 })}
        </p>
      ) : null}

      {tab === "unpaid" && (
        <p className="muted small" style={{ margin: "-4px 0 14px", display: "flex", gap: 6, alignItems: "center" }}>
          <Icon name="info" size={14} />{t("orders.unpaidHint")}
        </p>
      )}

      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}

      <div className="card">
        {loading && !data ? (
          <div style={{ padding: 14, display: "grid", gap: 10 }}>{Array.from({ length: 6 }, (_, i) => <div key={i} className="skeleton" style={{ height: 44 }} />)}</div>
        ) : data && data.data.length ? (
          <>
            {/* Phones: one card per order instead of a table cut off at the side. */}
            <div className="order-cards">
              {data.data.map((o) => {
                const stale = isStale(o, data.staleHours ?? 48);
                return (
                  <div key={o.id} className={`order-card ${flash.has(o.id) ? "flash" : ""} ${stale ? "stale" : ""}`} onClick={() => setOpen(o)}>
                    <div className="row" style={{ flexWrap: "nowrap" }}>
                      <span className="strong num">#{o.id}</span>
                      <StatusChip status={o.status} />
                      {stale && <span className="chip" style={{ ["--c" as any]: "var(--error)" }}>{t("orders.stale")}</span>}
                      <div className="grow" />
                      <span className="num strong">{money(o.total, lang)}</span>
                    </div>
                    <div className="row" style={{ flexWrap: "nowrap", marginTop: 8 }}>
                      <BranchChip info={branchOf(o, branches)} />
                      <div className="grow" />
                      <span className="muted small nowrap">{ago(o.createdAt, lang)}</span>
                    </div>
                    <div className="muted small ellipsis" style={{ marginTop: 6 }}>
                      {o.User?.name || o.User?.email || `#${o.userId}`} · {(o.OrderItem ?? []).map((i) => `${i.quantity}× ${i.titleSnap}`).join(", ")}
                    </div>
                    {NEXT[o.status] && (
                      <button className="btn sm" style={{ marginTop: 10, width: "100%" }} onClick={(e) => { e.stopPropagation(); patch(o, { status: NEXT[o.status]! }); }}>
                        {t(`orders.to.${NEXT[o.status]}`)}
                      </button>
                    )}
                  </div>
                );
              })}
            </div>
            <div className="table-wrap orders-table">
              <table>
                <thead>
                  <tr>
                    <th>#</th><th>{t("customer")}</th><th>{t("orders.branch")}</th><th className="hide-md">{t("items")}</th><th>{t("total")}</th>
                    <th className="hide-sm">{t("payment")}</th><th>{t("status")}</th><th className="hide-sm">{t("time")}</th><th />
                  </tr>
                </thead>
                <tbody>
                  {data.data.map((o) => (
                    <tr key={o.id} className={`clickable ${flash.has(o.id) ? "flash" : ""} ${isStale(o, data.staleHours ?? 48) ? "stale" : ""}`} onClick={() => setOpen(o)}>
                      <td className="strong num">
                        #{o.id}
                        {isStale(o, data.staleHours ?? 48) && <div><span className="chip" title={t("orders.staleRowHint")} style={{ ["--c" as any]: "var(--error)", marginTop: 4 }}>{t("orders.stale")}</span></div>}
                      </td>
                      <td>
                        <div className="row" style={{ flexWrap: "nowrap" }}>
                          <Avatar name={o.User?.name} email={o.User?.email} url={o.User?.avatarUrl} />
                          <div style={{ minWidth: 0 }}>
                            <div className="ellipsis strong" style={{ maxWidth: 200 }}>{o.User?.name || o.User?.email || `#${o.userId}`}</div>
                            {o.User?.name && <div className="muted small ellipsis" style={{ maxWidth: 200 }}>{o.User.email}</div>}
                          </div>
                        </div>
                      </td>
                      <td><BranchChip info={branchOf(o, branches)} /></td>
                      <td className="hide-md muted ellipsis" style={{ maxWidth: 220 }}>
                        {(o.OrderItem ?? []).map((i) => `${i.quantity}× ${i.titleSnap}`).join(", ")}
                      </td>
                      <td className="num strong nowrap">{money(o.total, lang)}</td>
                      <td className="hide-sm"><PayChip o={o} /></td>
                      <td onClick={(e) => e.stopPropagation()}>
                        <select className="chip" value={o.status} style={{ ["--c" as any]: STATUS_COLORS[o.status] }} onChange={(e) => patch(o, { status: e.target.value as OrderStatus })}>
                          {STATUSES.map((s) => <option key={s} value={s}>{t(`status.${s}`)}</option>)}
                        </select>
                      </td>
                      <td className="hide-sm muted small nowrap" title={dateTime(o.createdAt, lang)}>{ago(o.createdAt, lang)}</td>
                      <td onClick={(e) => e.stopPropagation()}>
                        {NEXT[o.status] && (
                          <button className="btn sm" onClick={() => patch(o, { status: NEXT[o.status]! })}>
                            {t(`orders.to.${NEXT[o.status]}`)}
                          </button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            {data.pagination.totalPages > 1 && (
              <div className="pager">
                <span className="muted small">{t("pageOf", { page: data.pagination.page, total: data.pagination.totalPages })}</span>
                <div className="row">
                  <button className="btn sm" disabled={page <= 1} onClick={() => setPage(page - 1)}>{t("prev")}</button>
                  <button className="btn sm" disabled={page >= data.pagination.totalPages} onClick={() => setPage(page + 1)}>{t("next")}</button>
                </div>
              </div>
            )}
          </>
        ) : (
          <Empty icon="orders" text={tab === "active" ? t("orders.noneActive") : t("orders.none")} />
        )}
      </div>

      {open && <OrderDrawer o={open} branch={branchOf(open, branches)} onClose={() => setOpen(null)} onPatch={patch} />}
    </div>
  );
}

function PayChip({ o }: { o: Order }) {
  const t = useT();
  const k = payKey(o.paymentStatus);
  const paid = k === "paid";
  const bad = k === "failed" || k === "cancelled" || k === "refunded";
  return (
    <span className="chip" style={{ ["--c" as any]: paid ? "var(--success)" : bad ? "var(--error)" : "var(--muted)" }}>
      {t(`pay.${o.paymentMethod}`)} · {t(`payStatus.${k}`)}
    </span>
  );
}

function OrderDrawer({ o, branch, onClose, onPatch }: { o: Order; branch: BranchInfo | null; onClose: () => void; onPatch: (o: Order, b: any) => void }) {
  const t = useT();
  const { lang } = useLang();
  const addr = o.addressSnapshot && (o.addressSnapshot.text || o.addressSnapshot.address || o.addressSnapshot.branch || JSON.stringify(o.addressSnapshot));

  return (
    <Drawer title={<>{t("order")} #{o.id} <StatusChip status={o.status} /> <BranchChip info={branch} /></>} onClose={onClose}
      footer={
        <>
          {o.status !== "cancelled" && o.status !== "completed" && (
            <button className="btn danger" onClick={() => onPatch(o, { status: "cancelled" })}>{t("orders.cancel")}</button>
          )}
          <div style={{ flex: 1 }} />
          {NEXT[o.status] && <button className="btn primary" onClick={() => onPatch(o, { status: NEXT[o.status] })}>{t(`orders.to.${NEXT[o.status]}`)}</button>}
        </>
      }>
      <div style={{ display: "grid", gap: 18 }}>
        <div>
          <div className="muted small" style={{ marginBottom: 8 }}>{t("status")}</div>
          <Seg value={o.status} onChange={(s) => onPatch(o, { status: s })} options={STATUSES.map((s) => ({ value: s, label: t(`status.${s}`) }))} />
        </div>

        <div className="card card-pad">
          <div className="lines">
            {(o.OrderItem ?? []).map((i) => (
              <div key={i.id} className="line">
                <span className="chip">{i.quantity}×</span>
                <span className="grow">{i.titleSnap}</span>
                <span className="num">{money(i.lineTotal, lang)}</span>
              </div>
            ))}
          </div>
          <div className="divider" />
          <dl className="kv" style={{ margin: 0 }}>
            <dt>{t("subtotal")}</dt><dd className="num">{money(o.subtotal, lang)}</dd>
            {Number(o.discount) > 0 && <><dt>{t("discount")}</dt><dd className="num">−{money(o.discount, lang)}{o.promoCode ? ` (${o.promoCode})` : ""}</dd></>}
            {Number(o.pointsUsed) > 0 && <><dt>{t("pointsUsed")}</dt><dd className="num">{o.pointsUsed}</dd></>}
            {Number(o.deliveryFee) > 0 && <><dt>{t("deliveryFee")}</dt><dd className="num">{money(o.deliveryFee, lang)}</dd></>}
            <dt className="strong" style={{ color: "var(--text)" }}>{t("total")}</dt><dd className="num strong" style={{ color: "var(--accent)" }}>{money(o.total, lang)}</dd>
          </dl>
        </div>

        {Array.isArray((o as any).statusHistory) && (o as any).statusHistory.length > 0 && (
          <div>
            <div className="muted small" style={{ marginBottom: 8 }}>{t("orders.history")}</div>
            <ol className="timeline">
              {((o as any).statusHistory as { status: string; at: string }[]).map((h, i) => (
                <li key={i}>
                  <span className="tl-dot" style={{ background: STATUS_COLORS[h.status] ?? "var(--muted)" }} />
                  <span className="strong">{t(`status.${h.status}`)}</span>
                  <span className="muted small">{dateTime(h.at, lang)}</span>
                </li>
              ))}
            </ol>
          </div>
        )}

        <dl className="kv" style={{ margin: 0 }}>
          <dt>{t("customer")}</dt><dd>{o.User?.name || "—"}<div className="muted small">{o.User?.email}</div></dd>
          <dt>{t("created")}</dt><dd>{dateTime(o.createdAt, lang)}</dd>
          <dt>{t("payment")}</dt><dd>{t(`pay.${o.paymentMethod}`)}</dd>
          <dt>{t("paymentStatus")}</dt>
          <dd>
            <select className="select" style={{ height: 34 }} value={o.paymentStatus ?? "Pending"} onChange={(e) => onPatch(o, { paymentStatus: e.target.value })}>
              {/* keep an old/unknown value selectable so it is shown as-is */}
              {!PAY_STATUSES.includes(o.paymentStatus ?? "Pending") && <option value={o.paymentStatus!}>{t(`payStatus.${payKey(o.paymentStatus)}`)}</option>}
              {PAY_STATUSES.map((s) => <option key={s} value={s}>{t(`payStatus.${payKey(s)}`)}</option>)}
            </select>
          </dd>
          {branch ? (
            <>
              <dt>{t("orders.branch")}</dt>
              <dd>
                <span className="strong" style={{ color: "var(--accent)" }}>{branch.name}</span>
                {branch.street && <div className="muted small">{branch.street}</div>}
              </dd>
            </>
          ) : (
            <>
              <dt>{t("orders.branch")}</dt>
              <dd>
                <span className="muted">{t("orders.noBranch")}</span>
                {addr && <div className="muted small">{addr}</div>}
              </dd>
            </>
          )}
          {o.notes && <><dt>{t("notes")}</dt><dd style={{ whiteSpace: "pre-wrap" }}>{o.notes}</dd></>}
        </dl>
      </div>
    </Drawer>
  );
}
