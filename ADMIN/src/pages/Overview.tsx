import { useEffect, useRef, useState } from "react";
import { Area, AreaChart, Bar, BarChart, CartesianGrid, Cell, Pie, PieChart, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import { api, Order, qs } from "../api";
import { ago, downloadCsv, money, num } from "../format";
import { useLang, useT } from "../i18n";
import { Avatar, Empty, ErrorBox, Icon, Seg, STATUS_COLORS, StatusChip, useAsync } from "../ui";

type Period = "today" | "week" | "month" | "all";
type Metric = "revenue" | "orders";

interface Overview {
  revenue: number; discounts: number; orders: number; validOrders: number; avgOrder: number; customers: number; newUsers: number;
  byStatus: Record<string, number>; byPayment: Record<string, { count: number; total: number }>;
  hourly: boolean; series: { date: string; revenue: number; orders: number }[];
  topItems: { menuItemId: number; title: string; qty: number; total: number }[];
  byHour?: { hour: number; orders: number; revenue: number }[];
  payments?: { attempts: number; paid: number; failed: number; failRate: number };
  byBranch?: { code: string; name: string; revenue: number; orders: number }[];
}

const STATUSES = ["pending", "preparing", "ready", "completed", "cancelled"];
const DAYS: Record<Period, number> = { today: 1, week: 7, month: 30, all: 0 };
const GOLD = "rgb(199,160,34)";
const SUCCESS = "#4caf50";

/** Current range, and the same stretch of time one period earlier (for the % change). */
function ranges(p: Period): { cur: Record<string, string>; prev: Record<string, string> | null } {
  if (p === "all") return { cur: {}, prev: null };
  const now = new Date();
  const start = new Date(now);
  start.setHours(0, 0, 0, 0);
  start.setDate(start.getDate() - (DAYS[p] - 1));
  const shift = DAYS[p] * 864e5;
  return {
    cur: { from: start.toISOString() },
    prev: { from: new Date(start.getTime() - shift).toISOString(), to: new Date(now.getTime() - shift).toISOString() },
  };
}

function fetchOverview(r: Record<string, string>) {
  return api.get<{ data: Overview }>(`/admin/analytics/overview${qs({ ...r, tz: new Date().getTimezoneOffset() })}`).then((x) => x.data);
}

const reducedMotion = () => typeof matchMedia === "function" && matchMedia("(prefers-reduced-motion: reduce)").matches;

/** Animates a number from its previous value to [target]. */
function useCountUp(target: number, ms = 900) {
  const [v, setV] = useState(() => (reducedMotion() ? target : 0));
  const from = useRef(0);
  useEffect(() => {
    if (reducedMotion()) { setV(target); from.current = target; return; }
    const start = performance.now();
    const a = from.current;
    let raf = 0;
    const step = (now: number) => {
      const k = Math.min(1, (now - start) / ms);
      const eased = 1 - Math.pow(1 - k, 3);
      setV(a + (target - a) * eased);
      if (k < 1) raf = requestAnimationFrame(step);
      else from.current = target;
    };
    raf = requestAnimationFrame(step);
    return () => { cancelAnimationFrame(raf); from.current = target; };
  }, [target, ms]);
  return v;
}

function delta(cur: number, prev: number | undefined) {
  if (prev === undefined) return null;
  if (prev === 0) return null; // nothing to compare with
  return ((cur - prev) / prev) * 100;
}

function greetingKey() {
  const h = new Date().getHours();
  return h < 12 ? "overview.hello.morning" : h < 18 ? "overview.hello.day" : "overview.hello.evening";
}

export default function OverviewPage() {
  const t = useT();
  const { lang } = useLang();
  const [period, setPeriodState] = useState<Period>(() => {
    const p = localStorage.getItem("dash_period") as Period | null;
    return p && p in DAYS ? p : "week";
  });
  const setPeriod = (p: Period) => { localStorage.setItem("dash_period", p); setPeriodState(p); };
  const [metric, setMetric] = useState<Metric>("revenue");

  const { data, error, loading, reload } = useAsync(
    async () => {
      const r = ranges(period);
      const [cur, prev] = await Promise.all([fetchOverview(r.cur), r.prev ? fetchOverview(r.prev).catch(() => null) : Promise.resolve(null)]);
      return { cur, prev };
    },
    [period],
    { poll: 60000 }
  );
  const recent = useAsync(() => api.get<{ data: Order[] }>("/admin/orders?limit=6").then((r) => r.data), [], { poll: 20000 });

  const cur = data?.cur;
  const prev = data?.prev ?? undefined;
  const fmtTick = (d: string) => (cur?.hourly ? d.slice(11, 16) : new Date(d).toLocaleDateString(lang === "ar" ? "ar-EG-u-nu-latn" : lang, { day: "2-digit", month: "short" }));
  const today = new Date().toLocaleDateString(lang === "ar" ? "ar-EG-u-nu-latn" : lang, { weekday: "long", day: "numeric", month: "long" });

  const kpis = cur && [
    { id: "revenue", icon: "money", label: t("kpi.revenue"), value: cur.revenue, fmt: (v: number) => money(v, lang), d: delta(cur.revenue, prev?.revenue), spark: cur.series.map((s) => s.revenue), hero: true },
    { id: "orders", icon: "bag", label: t("kpi.orders"), value: cur.orders, fmt: (v: number) => num(Math.round(v), lang), d: delta(cur.orders, prev?.orders), spark: cur.series.map((s) => s.orders) },
    { id: "avg", icon: "chart", label: t("kpi.avg"), value: cur.avgOrder, fmt: (v: number) => money(v, lang), d: delta(cur.avgOrder, prev?.avgOrder) },
    { id: "customers", icon: "users", label: t("kpi.customers"), value: cur.customers, fmt: (v: number) => num(Math.round(v), lang), d: delta(cur.customers, prev?.customers) },
    { id: "new", icon: "plus", label: t("kpi.newUsers"), value: cur.newUsers, fmt: (v: number) => num(Math.round(v), lang), d: delta(cur.newUsers, prev?.newUsers) },
  ];

  const statusTotal = cur ? STATUSES.reduce((a, s) => a + (cur.byStatus[s] ?? 0), 0) : 0;
  const pie = cur ? STATUSES.map((s) => ({ s, v: cur.byStatus[s] ?? 0 })).filter((x) => x.v > 0) : [];
  const topMax = cur?.topItems.reduce((m, x) => Math.max(m, x.total), 0) ?? 0;
  const topSum = cur?.topItems.reduce((m, x) => m + x.total, 0) ?? 0;
  const metricTotal = cur ? (metric === "revenue" ? money(cur.revenue, lang) : num(cur.orders, lang)) : "";
  const hours = cur?.byHour ?? [];
  const hourMax = hours.reduce((m, h) => Math.max(m, h.orders), 0);
  const peak = hourMax ? hours.filter((h) => h.orders === hourMax).map((h) => h.hour) : [];
  const branches = cur?.byBranch ?? [];
  const branchMax = branches.reduce((m, b) => Math.max(m, b.revenue), 0);
  const pay = cur?.payments;
  const hh = (h: number) => `${String(h).padStart(2, "0")}:00`;

  /** "No data" with a shortcut to the whole history, so an empty week isn't a dead end. */
  const noData = (icon: string) => (
    <Empty icon={icon} text={loading ? "…" : t("overview.noData")}
      action={!loading && period !== "all" ? <button className="btn ghost sm" onClick={() => setPeriod("all")}>{t("overview.showAll")}</button> : undefined} />
  );

  const exportCsv = () => {
    if (!cur) return;
    const rows: (string | number)[][] = [];
    for (const s of cur.series) rows.push([t("overview.csvDay"), s.date, s.orders, Math.round(s.revenue)]);
    for (const b of branches) rows.push([t("overview.csvBranch"), b.name || b.code || t("overview.noBranch"), b.orders, Math.round(b.revenue)]);
    for (const i of cur.topItems) rows.push([t("overview.csvItem"), i.title, i.qty, Math.round(i.total)]);
    for (const h of hours) if (h.orders) rows.push([t("overview.csvHour"), hh(h.hour), h.orders, Math.round(h.revenue)]);
    rows.push([t("kpi.revenue"), t(`period.${period}`), cur.orders, Math.round(cur.revenue)]);
    downloadCsv(`report-${period}-${new Date().toISOString().slice(0, 10)}.csv`, [t("overview.csvType"), t("overview.csvName"), t("kpi.orders"), t("kpi.revenue")], rows);
  };

  return (
    <div className="page dash">
      <div className="page-head">
        <div>
          <h1>{t(greetingKey())} 👋</h1>
          <div className="sub" style={{ textTransform: "capitalize" }}>{today}</div>
        </div>
        <div className="grow" />
        <Seg value={period} onChange={setPeriod} options={(["today", "week", "month", "all"] as Period[]).map((p) => ({ value: p, label: t(`period.${p}`) }))} />
        <button className="btn" onClick={exportCsv} disabled={!cur}><Icon name="download" size={16} /> {t("overview.export")}</button>
        <button className="btn icon" onClick={() => { reload(); recent.reload(); }} aria-label={t("refresh")}>
          <span className={loading ? "spin-once" : ""} style={{ display: "grid" }}><Icon name="refresh" size={16} /></span>
        </button>
      </div>

      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}

      <div className="dash-kpis">
        {(kpis ?? Array.from({ length: 5 }, () => null)).map((k, i) =>
          k ? (
            <Kpi key={k.id} index={i} {...k} vsPrev={t("overview.vsPrev")} />
          ) : (
            <div key={i} className={`skeleton ${i === 0 ? "kpi-hero" : ""}`} style={{ height: 132 }} />
          )
        )}
      </div>

      <div className="grid two" style={{ marginBottom: 16 }}>
        <div className="card card-pad" style={{ minHeight: 340 }}>
          <div className="card-head">
            <div>
              <h3 style={{ marginBottom: 2 }}>{metric === "revenue" ? t("overview.revenueChart") : t("kpi.orders")}</h3>
              <div className="big num">{metricTotal}</div>
            </div>
            <Seg value={metric} onChange={setMetric} options={[{ value: "revenue", label: t("kpi.revenue") }, { value: "orders", label: t("kpi.orders") }]} />
          </div>
          {loading && !cur ? <div className="skeleton" style={{ height: 250 }} /> : cur && cur.series.length ? (
            <ResponsiveContainer width="100%" height={250}>
              <AreaChart data={cur.series} margin={{ left: 0, right: 8, top: 10 }}>
                <defs>
                  <linearGradient id="dashArea" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor={GOLD} stopOpacity={0.4} />
                    <stop offset="100%" stopColor={GOLD} stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid stroke="#2a2a2a" strokeDasharray="3 6" vertical={false} />
                <XAxis dataKey="date" tickFormatter={fmtTick} stroke="#a7a7a7" fontSize={12} tickLine={false} axisLine={false} reversed={lang === "ar"} minTickGap={16} />
                <YAxis stroke="#a7a7a7" fontSize={12} tickLine={false} axisLine={false} width={64} orientation={lang === "ar" ? "right" : "left"} allowDecimals={metric === "revenue"} tickFormatter={(v) => num(v, lang)} />
                <Tooltip
                  cursor={{ stroke: GOLD, strokeOpacity: 0.4, strokeDasharray: "4 4" }}
                  contentStyle={{ background: "#1e1e1e", border: "1px solid #2a2a2a", borderRadius: 12, boxShadow: "0 12px 30px rgba(0,0,0,.4)" }}
                  labelStyle={{ color: "#a7a7a7", marginBottom: 4 }}
                  labelFormatter={(l) => fmtTick(String(l))}
                  formatter={(v) => [metric === "revenue" ? money(Number(v), lang) : num(Number(v), lang), metric === "revenue" ? t("kpi.revenue") : t("kpi.orders")]}
                />
                <Area key={metric} type="monotone" dataKey={metric} stroke={GOLD} strokeWidth={2.4} fill="url(#dashArea)" isAnimationActive={!reducedMotion()} animationDuration={800}
                  activeDot={{ r: 5, fill: GOLD, stroke: "#121212", strokeWidth: 2 }} />
              </AreaChart>
            </ResponsiveContainer>
          ) : (
            noData("chart")
          )}
        </div>

        <div className="card card-pad">
          <h3>{t("overview.byStatus")}</h3>
          <div className="donut-wrap">
            <div className="donut">
              <PieChart width={150} height={150}>
                  <Pie data={pie.length ? pie : [{ s: "none", v: 1 }]} dataKey="v" nameKey="s" innerRadius={54} outerRadius={75} paddingAngle={pie.length > 1 ? 3 : 0} stroke="none" animationDuration={800} isAnimationActive={!reducedMotion()}>
                    {(pie.length ? pie : [{ s: "none", v: 1 }]).map((x) => (
                      <Cell key={x.s} fill={x.s === "none" ? "#2a2a2a" : cssVar(STATUS_COLORS[x.s])} />
                    ))}
                  </Pie>
              </PieChart>
              <div className="donut-center">
                <b className="num">{num(statusTotal, lang)}</b>
                <span>{t("overview.ordersUnit")}</span>
              </div>
            </div>
            <div className="legend">
              {STATUSES.map((s) => {
                const v = cur?.byStatus[s] ?? 0;
                return (
                  <div key={s} className="legend-row">
                    <span className="dot" style={{ background: STATUS_COLORS[s] }} />
                    <span className="grow">{t(`status.${s}`)}</span>
                    <b className="num">{num(v, lang)}</b>
                    <span className="muted small num pct">{statusTotal ? Math.round((v / statusTotal) * 100) : 0}%</span>
                  </div>
                );
              })}
            </div>
          </div>
          {cur && Object.keys(cur.byPayment).length > 0 && (
            <>
              <div className="divider" />
              <h3>{t("overview.payment")}</h3>
              <div className="lines">
                {Object.entries(cur.byPayment).map(([k, v]) => (
                  <div key={k} className="line pay-line">
                    <span className="pay-ico"><Icon name="money" size={15} /></span>
                    <span className="grow">{t(`pay.${k}`)}</span>
                    <span className="muted small num">{num(v.count, lang)}</span>
                    <b className="num">{money(v.total, lang)}</b>
                  </div>
                ))}
              </div>
            </>
          )}
        </div>
      </div>

      <div className="grid two-even" style={{ marginBottom: 16 }}>
        <div className="card card-pad">
          <div className="card-head">
            <div>
              <h3 style={{ marginBottom: 2 }}>{t("overview.busyHours")}</h3>
              {peak.length ? <div className="muted small">{t("overview.peak")}: <b className="num">{peak.slice(0, 3).map(hh).join(", ")}</b></div> : null}
            </div>
          </div>
          {hourMax ? (
            <ResponsiveContainer width="100%" height={200}>
              <BarChart data={hours} margin={{ left: 0, right: 8, top: 10 }}>
                <CartesianGrid stroke="#2a2a2a" strokeDasharray="3 6" vertical={false} />
                <XAxis dataKey="hour" tickFormatter={(h) => String(h).padStart(2, "0")} stroke="#a7a7a7" fontSize={11} tickLine={false} axisLine={false} reversed={lang === "ar"} interval={2} />
                <YAxis stroke="#a7a7a7" fontSize={12} tickLine={false} axisLine={false} width={32} allowDecimals={false} orientation={lang === "ar" ? "right" : "left"} />
                <Tooltip
                  cursor={{ fill: "rgba(199,160,34,.08)" }}
                  contentStyle={{ background: "#1e1e1e", border: "1px solid #2a2a2a", borderRadius: 12 }}
                  labelStyle={{ color: "#a7a7a7", marginBottom: 4 }}
                  labelFormatter={(h) => hh(Number(h))}
                  formatter={(v) => [num(Number(v), lang), t("kpi.orders")]}
                />
                <Bar dataKey="orders" radius={[6, 6, 0, 0]} isAnimationActive={!reducedMotion()}>
                  {hours.map((h) => <Cell key={h.hour} fill={GOLD} fillOpacity={h.orders === hourMax ? 1 : 0.45} />)}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          ) : (
            noData("clock")
          )}
        </div>

        <div className="card card-pad">
          <h3>{t("overview.byBranch")}</h3>
          {branches.length ? (
            <div className="top-list">
              {branches.map((b) => (
                <div key={b.code || "none"} className="top-row">
                  <span className="pay-ico"><Icon name="map" size={15} /></span>
                  <div className="grow" style={{ minWidth: 0 }}>
                    <div className="row" style={{ justifyContent: "space-between", flexWrap: "nowrap", gap: 12 }}>
                      <span className={`strong ellipsis ${b.code ? "" : "muted"}`}>{b.name || b.code || t("overview.noBranch")}</span>
                      <b className="num nowrap">{money(b.revenue, lang)}</b>
                    </div>
                    <div className="row" style={{ flexWrap: "nowrap", gap: 10, marginTop: 6 }}>
                      <div className="bar thin grow"><div style={{ width: `${branchMax ? (b.revenue / branchMax) * 100 : 0}%`, background: GOLD }} /></div>
                      <span className="muted small num nowrap">{num(b.orders, lang)} {t("overview.ordersUnit")}</span>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            noData("map")
          )}
          {pay && pay.attempts > 0 && (
            <>
              <div className="divider" />
              <h3>{t("overview.cardPayments")}</h3>
              <div className="row" style={{ justifyContent: "space-between", flexWrap: "nowrap", gap: 12 }}>
                <span className="muted small">{t("overview.paidOf", { paid: num(pay.paid, lang), all: num(pay.attempts, lang) })}</span>
                <b className="num nowrap" style={{ color: pay.failRate > 0.3 ? "var(--error)" : undefined }}>
                  {t("overview.failRate")}: {Math.round(pay.failRate * 100)}%
                </b>
              </div>
              <div className="bar thin" style={{ marginTop: 8 }}><div style={{ width: `${(1 - pay.failRate) * 100}%`, background: SUCCESS }} /></div>
              <div className="muted small" style={{ marginTop: 8 }}>{t("overview.failHint")}</div>
            </>
          )}
        </div>
      </div>

      <div className="grid two-even">
        <div className="card card-pad">
          <h3>{t("overview.topItems")}</h3>
          {cur && cur.topItems.length ? (
            <div className="top-list">
              {cur.topItems.map((it, i) => (
                <div key={it.menuItemId} className="top-row" style={{ animationDelay: `${i * 40}ms` }}>
                  <span className={`rank r${i + 1}`}>{i + 1}</span>
                  <div className="grow" style={{ minWidth: 0 }}>
                    <div className="row" style={{ justifyContent: "space-between", flexWrap: "nowrap", gap: 12 }}>
                      <span className="strong ellipsis">{it.title}</span>
                      <b className="num nowrap">{money(it.total, lang)}</b>
                    </div>
                    <div className="row" style={{ flexWrap: "nowrap", gap: 10, marginTop: 6 }}>
                      <div className="bar thin grow"><div style={{ width: `${topMax ? (it.total / topMax) * 100 : 0}%`, background: GOLD }} /></div>
                      <span className="muted small num nowrap">× {num(it.qty, lang)} · {topSum ? Math.round((it.total / topSum) * 100) : 0}%</span>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            noData("star")
          )}
        </div>

        <div className="card card-pad">
          <div className="card-head">
            <h3 style={{ margin: 0 }}>{t("overview.recent")}</h3>
            <span className="live"><span className="dot" />{t("live")}</span>
          </div>
          {recent.data && recent.data.length ? (
            <div className="recent">
              {recent.data.map((o, i) => (
                <button key={o.id} className="recent-row" style={{ animationDelay: `${i * 40}ms` }} onClick={() => (location.hash = "/orders")}>
                  <Avatar name={o.User?.name} email={o.User?.email} url={o.User?.avatarUrl} />
                  <div className="grow" style={{ minWidth: 0, textAlign: "start" }}>
                    <div className="strong ellipsis">#{o.id} · {o.User?.name || o.User?.email || "—"}</div>
                    <div className="muted small">{ago(o.createdAt, lang)}</div>
                  </div>
                  <StatusChip status={o.status} />
                  <b className="num nowrap" style={{ minWidth: 72, textAlign: "end" }}>{money(o.total, lang)}</b>
                </button>
              ))}
            </div>
          ) : recent.loading && !recent.data ? (
            <div className="recent">{Array.from({ length: 4 }, (_, i) => <div key={i} className="skeleton" style={{ height: 52 }} />)}</div>
          ) : (
            <Empty icon="bag" text={t("overview.noOrders")} />
          )}
          <div className="divider" style={{ margin: "14px 0 10px" }} />
          <button className="btn ghost sm" style={{ width: "100%" }} onClick={() => (location.hash = "/orders")}>
            {t("overview.viewAll")} <span className="flip-rtl" style={{ display: "grid" }}><Icon name="next" size={15} /></span>
          </button>
        </div>
      </div>
    </div>
  );
}

/** recharts needs a real colour, not a CSS variable. */
function cssVar(v: string) {
  const m = /var\((--[\w-]+)\)/.exec(v);
  return m ? getComputedStyle(document.documentElement).getPropertyValue(m[1]).trim() || "#a7a7a7" : v;
}

function Kpi(p: {
  id: string; index: number; icon: string; label: string; value: number; fmt: (v: number) => string;
  d: number | null; spark?: number[]; hero?: boolean; vsPrev: string;
}) {
  const v = useCountUp(p.value);
  const up = (p.d ?? 0) >= 0;
  return (
    <div className={`card kpi ${p.hero ? "kpi-hero" : ""}`} style={{ animation: `fadeUp .45s ${p.index * 60}ms var(--ease) both` }}>
      <div className="label"><span className="icon"><Icon name={p.icon} size={16} /></span>{p.label}</div>
      <div className="value num">{p.fmt(v)}</div>
      <div className="kpi-foot">
        {p.d !== null ? (
          <span className={`delta ${up ? "up" : "down"}`} title={p.vsPrev}>
            {up ? "▲" : "▼"} {Math.abs(p.d) >= 1000 ? "999+" : Math.abs(p.d).toFixed(Math.abs(p.d) < 10 ? 1 : 0)}%
          </span>
        ) : <span />}
        {p.d !== null && <span className="muted small ellipsis">{p.vsPrev}</span>}
      </div>
      {p.spark && p.spark.length > 1 && <Spark values={p.spark} color={p.hero ? GOLD : (p.d ?? 0) < 0 ? "#ff6b6b" : SUCCESS} />}
    </div>
  );
}

function Spark({ values, color }: { values: number[]; color: string }) {
  const w = 120, h = 36;
  const max = Math.max(...values), min = Math.min(...values);
  const span = max - min || 1;
  const pts = values.map((v, i) => [(i / (values.length - 1)) * w, h - 3 - ((v - min) / span) * (h - 6)]);
  const line = pts.map(([x, y], i) => `${i ? "L" : "M"}${x.toFixed(1)},${y.toFixed(1)}`).join(" ");
  const id = `sp${color.replace(/\W/g, "")}`;
  return (
    <svg className="spark" viewBox={`0 0 ${w} ${h}`} preserveAspectRatio="none" aria-hidden>
      <defs>
        <linearGradient id={id} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity={0.3} />
          <stop offset="100%" stopColor={color} stopOpacity={0} />
        </linearGradient>
      </defs>
      <path d={`${line} L${w},${h} L0,${h} Z`} fill={`url(#${id})`} />
      <path d={line} fill="none" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round" vectorEffect="non-scaling-stroke" className="spark-line" />
    </svg>
  );
}
