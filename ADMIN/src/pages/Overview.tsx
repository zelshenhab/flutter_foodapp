import { useState } from "react";
import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import { api, qs } from "../api";
import { money, num } from "../format";
import { useLang, useT } from "../i18n";
import { Empty, ErrorBox, Icon, Seg, STATUS_COLORS, useAsync } from "../ui";

type Period = "today" | "week" | "month" | "all";

interface Overview {
  revenue: number; discounts: number; orders: number; validOrders: number; avgOrder: number; customers: number; newUsers: number;
  byStatus: Record<string, number>; byPayment: Record<string, { count: number; total: number }>;
  hourly: boolean; series: { date: string; revenue: number; orders: number }[];
  topItems: { menuItemId: number; title: string; qty: number; total: number }[];
}

function range(p: Period) {
  const now = new Date();
  const start = new Date(now);
  start.setHours(0, 0, 0, 0);
  if (p === "today") return { from: start.toISOString() };
  if (p === "week") { start.setDate(start.getDate() - 6); return { from: start.toISOString() }; }
  if (p === "month") { start.setDate(start.getDate() - 29); return { from: start.toISOString() }; }
  return {};
}

export default function OverviewPage() {
  const t = useT();
  const { lang } = useLang();
  const [period, setPeriod] = useState<Period>("week");
  const { data, error, loading, reload } = useAsync(
    () => api.get<{ data: Overview }>(`/admin/analytics/overview${qs({ ...range(period), tz: new Date().getTimezoneOffset() })}`).then((r) => r.data),
    [period],
    { poll: 60000 }
  );

  const kpis = data && [
    { icon: "money", label: t("kpi.revenue"), value: money(data.revenue, lang) },
    { icon: "bag", label: t("kpi.orders"), value: num(data.orders, lang) },
    { icon: "chart", label: t("kpi.avg"), value: money(data.avgOrder, lang) },
    { icon: "users", label: t("kpi.customers"), value: num(data.customers, lang) },
    { icon: "plus", label: t("kpi.newUsers"), value: num(data.newUsers, lang) },
  ];

  const statusTotal = data ? Object.values(data.byStatus).reduce((a, b) => a + b, 0) : 0;
  const fmtTick = (d: string) => (data?.hourly ? d.slice(11, 16) : new Date(d).toLocaleDateString(lang === "ar" ? "ar-EG-u-nu-latn" : lang, { day: "2-digit", month: "short" }));

  return (
    <div className="page">
      <div className="page-head">
        <div>
          <h1>{t("nav.overview")}</h1>
          <div className="sub">{t("overview.sub")}</div>
        </div>
        <div className="grow" />
        <Seg value={period} onChange={setPeriod} options={(["today", "week", "month", "all"] as Period[]).map((p) => ({ value: p, label: t(`period.${p}`) }))} />
        <button className="btn icon" onClick={() => reload()} aria-label={t("refresh")}><Icon name="refresh" size={16} /></button>
      </div>

      {error ? <ErrorBox error={error} onRetry={() => reload()} /> : null}

      <div className="grid kpis" style={{ marginBottom: 16 }}>
        {(kpis ?? Array.from({ length: 5 }, () => null)).map((k, i) =>
          k ? (
            <div key={i} className="card kpi" style={{ animation: `fadeUp .4s ${i * 50}ms var(--ease) both` }}>
              <div className="label"><span className="icon"><Icon name={k.icon} size={16} /></span>{k.label}</div>
              <div className="value num">{k.value}</div>
            </div>
          ) : (
            <div key={i} className="skeleton" style={{ height: 96 }} />
          )
        )}
      </div>

      <div className="grid two" style={{ marginBottom: 16 }}>
        <div className="card card-pad" style={{ minHeight: 320 }}>
          <h3>{t("overview.revenueChart")}</h3>
          {loading && !data ? <div className="skeleton" style={{ height: 260 }} /> : data && data.series.length ? (
            <ResponsiveContainer width="100%" height={260}>
              <AreaChart data={data.series} margin={{ left: 0, right: 8, top: 6 }}>
                <defs>
                  <linearGradient id="rev" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="rgb(199,160,34)" stopOpacity={0.35} />
                    <stop offset="100%" stopColor="rgb(199,160,34)" stopOpacity={0} />
                  </linearGradient>
                </defs>
                <CartesianGrid stroke="#2a2a2a" vertical={false} />
                <XAxis dataKey="date" tickFormatter={fmtTick} stroke="#a7a7a7" fontSize={12} tickLine={false} axisLine={false} reversed={lang === "ar"} />
                <YAxis stroke="#a7a7a7" fontSize={12} tickLine={false} axisLine={false} width={64} orientation={lang === "ar" ? "right" : "left"} tickFormatter={(v) => num(v, lang)} />
                <Tooltip
                  contentStyle={{ background: "#1e1e1e", border: "1px solid #2a2a2a", borderRadius: 10 }}
                  labelFormatter={(l) => fmtTick(String(l))}
                  formatter={(v, name) => [name === "revenue" ? money(Number(v), lang) : num(Number(v), lang), name === "revenue" ? t("kpi.revenue") : t("kpi.orders")]}
                />
                <Area type="monotone" dataKey="revenue" stroke="rgb(199,160,34)" strokeWidth={2.2} fill="url(#rev)" animationDuration={700} />
              </AreaChart>
            </ResponsiveContainer>
          ) : (
            <Empty icon="chart" text={t("overview.noData")} />
          )}
        </div>

        <div className="card card-pad">
          <h3>{t("overview.byStatus")}</h3>
          <div style={{ display: "grid", gap: 14 }}>
            {["pending", "preparing", "ready", "completed", "cancelled"].map((s) => {
              const v = data?.byStatus[s] ?? 0;
              return (
                <div key={s} style={{ display: "grid", gap: 6 }}>
                  <div className="row" style={{ justifyContent: "space-between" }}>
                    <span>{t(`status.${s}`)}</span>
                    <b className="num">{num(v, lang)}</b>
                  </div>
                  <div className="bar"><div style={{ width: `${statusTotal ? (v / statusTotal) * 100 : 0}%`, background: STATUS_COLORS[s] }} /></div>
                </div>
              );
            })}
          </div>
          {data && Object.keys(data.byPayment).length > 0 && (
            <>
              <div className="divider" />
              <h3>{t("overview.payment")}</h3>
              <div className="lines">
                {Object.entries(data.byPayment).map(([k, v]) => (
                  <div key={k} className="line">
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

      <div className="card">
        <div className="card-pad" style={{ paddingBottom: 0 }}><h3>{t("overview.topItems")}</h3></div>
        {data && data.topItems.length ? (
          <div className="table-wrap">
            <table>
              <thead><tr><th>#</th><th>{t("item")}</th><th>{t("qty")}</th><th>{t("kpi.revenue")}</th></tr></thead>
              <tbody>
                {data.topItems.map((it, i) => (
                  <tr key={it.menuItemId}>
                    <td className="muted num">{i + 1}</td>
                    <td className="strong">{it.title}</td>
                    <td className="num">{num(it.qty, lang)}</td>
                    <td className="num">{money(it.total, lang)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <Empty icon="star" text={loading ? "…" : t("overview.noData")} />
        )}
      </div>
    </div>
  );
}
