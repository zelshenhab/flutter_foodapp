import { useEffect, useState } from "react";
import { api, Paged, qs, User } from "../api";
import { date, dateTime, downloadCsv, money, num } from "../format";
import { useLang, useT } from "../i18n";
import { Avatar, Chip, Drawer, Empty, ErrorBox, Field, Icon, Loading, SearchBox, Seg, Spinner, StatusChip, useAsync, useConfirm, useDebounced, useToast } from "../ui";

const ROLE_COLOR: Record<string, string> = { admin: "var(--accent)", manager: "var(--warning)", customer: "var(--muted)" };

export default function Users() {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const [search, setSearch] = useState("");
  const [filter, setFilter] = useState<"all" | "admin" | "manager" | "blocked">("all");
  const [page, setPage] = useState(1);
  const [open, setOpen] = useState<number | null>(null);
  const [sort, setSort] = useState<"new" | "points" | "spent" | "orders">("new");
  const [exporting, setExporting] = useState(false);
  const q = useDebounced(search);
  useEffect(() => setPage(1), [q, filter, sort]);
  const params = { search: q, sort, role: filter === "admin" || filter === "manager" ? filter : "", blocked: filter === "blocked" ? "true" : "" };

  const { data, error, loading, reload } = useAsync(
    () =>
      api.get<Paged<User>>(
        `/admin/users${qs({ ...params, page, limit: 25 })}`
      ),
    [q, page, filter, sort]
  );

  // Everyone matching the current search / filter / sort, as an Excel file.
  const exportCsv = async () => {
    setExporting(true);
    try {
      const r = await api.get<Paged<User>>(`/admin/users${qs({ ...params, all: "1" })}`);
      downloadCsv(
        `customers-${new Date().toISOString().slice(0, 10)}.csv`,
        ["ID", t("name"), "E-mail", t("role"), t("points"), t("users.ordersCol"), t("users.spentCol"), t("users.lastOrder"), t("users.joined"), t("users.lastSeen")],
        r.data.map((u) => [
          u.id, u.name ?? "", u.email, t(`role.${u.role ?? "customer"}`), u.loyaltyPoints ?? 0, u.ordersCount ?? 0,
          Math.round(u.totalSpent ?? 0), u.lastOrderAt ? dateTime(u.lastOrderAt, lang) : "", date(u.createdAt, lang), dateTime(u.lastActiveAt, lang),
        ])
      );
      toast.ok(t("users.exported", { n: r.data.length }));
    } catch (e) {
      toast.err(e);
    } finally {
      setExporting(false);
    }
  };

  return (
    <div className="page">
      <div className="page-head">
        <div><h1>{t("nav.users")}</h1><div className="sub">{data ? t("users.total", { n: num(data.pagination.total, lang) }) : t("users.sub")}</div></div>
        <div className="grow" />
        <button className="btn" disabled={exporting} onClick={exportCsv}>{exporting ? <Spinner /> : <Icon name="download" size={16} />}{t("users.export")}</button>
      </div>
      <div className="row" style={{ marginBottom: 14 }}>
        <SearchBox value={search} onChange={setSearch} placeholder={t("users.search")} />
        <Seg value={filter} onChange={setFilter} options={[{ value: "all", label: t("all") }, { value: "admin", label: t("role.admin") }, { value: "manager", label: t("role.manager") }, { value: "blocked", label: t("users.blocked") }]} />
        <label className="filter">
          <span className="muted small">{t("users.sortBy")}</span>
          <select className="select" value={sort} onChange={(e) => setSort(e.target.value as any)}>
            <option value="new">{t("users.sort.new")}</option>
            <option value="spent">{t("users.sort.spent")}</option>
            <option value="orders">{t("users.sort.orders")}</option>
            <option value="points">{t("users.sort.points")}</option>
          </select>
        </label>
      </div>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}
      <div className="card">
        {loading && !data ? (
          <div style={{ padding: 14, display: "grid", gap: 10 }}>{Array.from({ length: 6 }, (_, i) => <div key={i} className="skeleton" style={{ height: 44 }} />)}</div>
        ) : data?.data.length ? (
          <>
            <div className="table-wrap">
              <table>
                <thead><tr><th>{t("user")}</th><th className="hide-sm">{t("role")}</th><th>{t("users.ordersCol")}</th><th>{t("users.spentCol")}</th><th>{t("points")}</th><th className="hide-md">{t("users.lastOrder")}</th><th className="hide-sm">{t("users.joined")}</th><th className="hide-md">{t("users.lastSeen")}</th></tr></thead>
                <tbody>
                  {data.data.map((u) => (
                    <tr key={u.id} className="clickable" onClick={() => setOpen(u.id)} style={u.blocked ? { opacity: 0.6 } : undefined}>
                      <td>
                        <div className="row" style={{ flexWrap: "nowrap" }}>
                          <Avatar name={u.name} email={u.email} url={u.avatarUrl} />
                          <div style={{ minWidth: 0 }}>
                            <div className="strong ellipsis" style={{ maxWidth: 260 }}>{u.name || "—"} {u.blocked && <Chip color="var(--error)">{t("users.blockedOne")}</Chip>}</div>
                            <div className="muted small ellipsis" style={{ maxWidth: 260 }}>{u.email}</div>
                          </div>
                        </div>
                      </td>
                      <td className="hide-sm"><Chip color={ROLE_COLOR[u.role ?? "customer"]}>{t(`role.${u.role ?? "customer"}`)}</Chip></td>
                      <td className="num">{u.ordersCount ? <span className="strong">{num(u.ordersCount, lang)}</span> : <span className="muted">0</span>}</td>
                      <td className="num nowrap">{u.totalSpent ? <span className="strong" style={{ color: "var(--accent)" }}>{money(u.totalSpent, lang)}</span> : <span className="muted">—</span>}</td>
                      <td className="num">{num(u.loyaltyPoints, lang)}</td>
                      <td className="hide-md muted small nowrap">{u.lastOrderAt ? date(u.lastOrderAt, lang) : "—"}</td>
                      <td className="hide-sm muted small nowrap">{date(u.createdAt, lang)}</td>
                      <td className="hide-md muted small nowrap">{dateTime(u.lastActiveAt, lang)}</td>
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
          <Empty icon="users" text={t("users.empty")} />
        )}
      </div>
      {open !== null && <UserDrawer id={open} onClose={() => setOpen(null)} onChanged={() => reload(true)} />}
    </div>
  );
}

type UserOrder = { id: number; status: string; total: number; createdAt: string; paymentStatus?: string; paymentMethod?: string; addressSnapshot?: any; promoCode?: string | null; OrderItem?: { titleSnap: string; quantity: number }[] };
type UserDetail = User & { orders: UserOrder[]; transactions: { id: number; points: number; type: string; description?: string; createdAt: string }[] };

function UserDrawer({ id, onClose, onChanged }: { id: number; onClose: () => void; onChanged: () => void }) {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const confirm = useConfirm();
  const { data, setData, error, loading, reload } = useAsync(() => api.get<{ data: UserDetail }>(`/admin/users/${id}`).then((r) => r.data), [id]);
  const [name, setName] = useState("");
  const [delta, setDelta] = useState("");
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);
  useEffect(() => setName(data?.name ?? ""), [data?.name]);

  const patch = async (body: Partial<User>, okText = t("savedLive")) => {
    setBusy(true);
    try {
      const r = await api.patch<{ data: User }>(`/admin/users/${id}`, body);
      setData((d) => d && { ...d, ...r.data });
      toast.ok(okText);
      onChanged();
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  const points = async (sign: 1 | -1) => {
    const n = Math.abs(Math.round(Number(delta)));
    if (!n) return;
    setBusy(true);
    try {
      await api.post(`/admin/users/${id}/points`, { delta: sign * n, reason: reason.trim() || undefined });
      setDelta("");
      setReason("");
      toast.ok(t("users.pointsDone"));
      reload(true);
      onChanged();
    } catch (e) {
      toast.err(e);
    } finally {
      setBusy(false);
    }
  };

  const toggleBlock = async () => {
    if (!data) return;
    if (!data.blocked && !(await confirm({ title: t("users.blockQ", { email: data.email }), text: t("users.blockHint"), ok: t("users.block"), danger: true }))) return;
    patch({ blocked: !data.blocked });
  };

  return (
    <Drawer title={t("user")} onClose={onClose}>
      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : loading && !data ? <Loading /> : data && (
        <div style={{ display: "grid", gap: 20 }}>
          <div className="row" style={{ flexWrap: "nowrap" }}>
            <div style={{ transform: "scale(1.3)", margin: "0 8px" }}><Avatar name={data.name} email={data.email} url={data.avatarUrl} /></div>
            <div style={{ minWidth: 0 }}>
              <div className="strong" style={{ fontSize: 17 }}>{data.name || "—"}</div>
              <div className="muted ellipsis">{data.email}</div>
            </div>
          </div>

          <OrdersBlock orders={data.orders} />

          <div className="grid" style={{ gridTemplateColumns: "1fr 1fr 1fr", gap: 10 }}>
            <div className="card kpi"><div className="label">{t("points")}</div><div className="value num" style={{ fontSize: 22, color: "var(--accent)" }}>{num(data.loyaltyPoints, lang)}</div></div>
            <div className="card kpi"><div className="label">{t("users.earned")}</div><div className="value num" style={{ fontSize: 22 }}>{num(data.totalPointsEarned, lang)}</div></div>
            <div className="card kpi"><div className="label">{t("users.spent")}</div><div className="value num" style={{ fontSize: 22 }}>{num(data.totalPointsRedeemed, lang)}</div></div>
          </div>

          <div className="card card-pad" style={{ display: "grid", gap: 12 }}>
            <Field label={t("name")}>
              <div className="row" style={{ flexWrap: "nowrap" }}>
                <input className="input" value={name} onChange={(e) => setName(e.target.value)} />
                <button className="btn" disabled={busy || name === (data.name ?? "")} onClick={() => patch({ name })}>{t("save")}</button>
              </div>
            </Field>
            <div className="field">
              <span>{t("role")}</span>
              <Seg value={(data.role ?? "customer") as string} onChange={(role) => patch({ role })} options={["customer", "manager", "admin"].map((r) => ({ value: r, label: t(`role.${r}`) }))} />
              <span className="hint">{t("users.roleHint")}</span>
            </div>
            <button className={`btn ${data.blocked ? "" : "danger"}`} disabled={busy} onClick={toggleBlock}>{data.blocked ? t("users.unblock") : t("users.block")}</button>
          </div>

          <div className="card card-pad" style={{ display: "grid", gap: 10 }}>
            <h3 style={{ margin: 0 }}>{t("users.adjust")}</h3>
            <div className="row" style={{ flexWrap: "nowrap" }}>
              <input className="input" type="number" min={1} placeholder={t("points")} value={delta} onChange={(e) => setDelta(e.target.value)} style={{ maxWidth: 120 }} />
              <input className="input" placeholder={t("users.reason")} value={reason} onChange={(e) => setReason(e.target.value)} />
            </div>
            <div className="row">
              <button className="btn" disabled={busy || !Number(delta)} onClick={() => points(1)}>{busy ? <Spinner /> : <Icon name="plus" size={15} />}{t("users.add")}</button>
              <button className="btn danger" disabled={busy || !Number(delta)} onClick={() => points(-1)}>{t("users.subtract")}</button>
            </div>
          </div>

          {data.transactions.length > 0 && (
            <div>
              <h3>{t("users.history")}</h3>
              <div className="lines">
                {data.transactions.map((x) => (
                  <div key={x.id} className="line">
                    <b className="num" style={{ color: x.points >= 0 ? "var(--success)" : "var(--error)", minWidth: 60 }}>{x.points > 0 ? "+" : ""}{x.points}</b>
                    <span className="grow small ellipsis">{x.description || x.type}</span>
                    <span className="muted small">{date(x.createdAt, lang)}</span>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      )}
    </Drawer>
  );
}

/** Paid / cash orders count as purchases; unfinished card checkouts don't. */
const isReal = (o: UserOrder) => o.paymentMethod === "cod" || /^paid$/i.test(o.paymentStatus ?? "") || o.paymentStatus === "Refunded";

/** The customer's orders: totals on top, then each order (tap → opens it in Orders). */
function OrdersBlock({ orders }: { orders: UserOrder[] }) {
  const t = useT();
  const { lang } = useLang();
  const real = orders.filter((o) => isReal(o));
  const spent = real.filter((o) => o.status !== "cancelled").reduce((s, o) => s + Number(o.total || 0), 0);
  const openOrder = (id: number) => {
    sessionStorage.setItem("orders_open", String(id));
    location.hash = "/orders";
  };
  return (
    <div className="card card-pad" style={{ display: "grid", gap: 12 }}>
      <div className="row" style={{ flexWrap: "nowrap" }}>
        <h3 style={{ margin: 0 }}>{t("users.orders")}</h3>
        <div className="grow" />
        <span className="chip">{t("users.ordersCount", { n: real.length })}</span>
        <span className="chip" style={{ ["--c" as any]: "var(--accent)" }}>{money(spent, lang)}</span>
      </div>
      {real.length ? (
        <div className="user-orders">
          {real.map((o) => (
            <button key={o.id} className="user-order" onClick={() => openOrder(o.id)}>
              <div className="row" style={{ flexWrap: "nowrap" }}>
                <b className="num">#{o.id}</b>
                <StatusChip status={o.status} />
                <div className="grow" />
                <span className="num strong">{money(o.total, lang)}</span>
                <Icon name="next" size={14} />
              </div>
              <div className="muted small ellipsis" style={{ marginTop: 4 }}>
                {(o.OrderItem ?? []).map((i) => `${i.quantity}× ${i.titleSnap}`).join(", ") || "—"}
              </div>
              <div className="muted small" style={{ marginTop: 2 }}>
                {dateTime(o.createdAt, lang)}
                {o.addressSnapshot?.branchName ? ` · ${o.addressSnapshot.branchName}` : ""}
                {o.promoCode ? ` · ${o.promoCode}` : ""}
              </div>
            </button>
          ))}
        </div>
      ) : (
        <div className="muted">{t("users.noOrders")}</div>
      )}
    </div>
  );
}
