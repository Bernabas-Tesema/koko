import { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";
import { ArrowDownRight, ArrowRight, ArrowUpRight, Bike, ChefHat, Clock, Headphones, Wallet } from "lucide-react";
import { api, session } from "../api/client";
import { Card, DataTable, ErrorState, Segmented, Spinner, Stat, StatusBadge, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { compact, money, timeAgo } from "../lib/format";

// Validated reference palette (dataviz skill): slot 1 blue, slot 2 orange.
const SERIES_1 = "#257de0";
const SERIES_2 = "#f47230";
const GRID = "#ECECEE";
const AXIS = "#71717A";

interface DashboardData {
  kpis: Record<string, number | string | null>;
  series: { date: string; orders: number; delivered: number; cancelled: number; revenue: string; commission: string }[];
  status_breakdown: { status: string; count: number }[];
  top_restaurants: { id: string; name: string; orders: number; revenue: string }[];
  payment_mix: { method: string; count: number; amount: string }[];
  recent_orders: any[];
}

interface TipProps {
  active?: boolean;
  payload?: { dataKey?: string | number; name?: string; value?: number | string; color?: string }[];
  label?: string;
  fmt: (v: number, key: string) => string;
}

function ChartTooltip({ active, payload, label, fmt }: TipProps) {
  if (!active || !payload?.length) return null;
  return (
    <div className="rounded-xl border border-line bg-white px-3 py-2 text-xs shadow-pop">
      <p className="mb-1 font-semibold text-ink">{label}</p>
      {payload.map((p) => (
        <p key={String(p.dataKey)} className="flex items-center gap-2 text-ink-2">
          <span className="h-2 w-2 rounded-full" style={{ background: p.color }} />
          {p.name}: <span className="font-semibold tabular-nums text-ink">{fmt(Number(p.value), String(p.dataKey))}</span>
        </p>
      ))}
    </div>
  );
}

export default function Dashboard() {
  const { t, s: label, lang } = useI18n();
  const navigate = useNavigate();
  const [days, setDays] = useState<"7" | "14" | "30">("14");
  const [view, setView] = useState<"chart" | "table">("chart");
  const { data, error, loading, reload } = useAsync<DashboardData>(() => api(`/admin/dashboard/?days=${days}`), [days], 30000);

  if (error && !data) return <ErrorState message={error} onRetry={reload} />;
  if (loading && !data) return <Spinner label={t("loading")} />;
  if (!data) return null;

  const k = data.kpis;
  const hour = new Date().getHours();
  const greeting = hour < 12 ? t("goodMorning") : hour < 18 ? t("goodAfternoon") : t("goodEvening");
  const name = session.get()?.user.full_name.split(" ")[0] ?? "";
  const dayLabel = (d: string) => new Date(d).toLocaleDateString(lang === "am" ? "am-ET" : "en-GB", { day: "numeric", month: "short" });
  const series = data.series.map((s) => ({ ...s, label: dayLabel(s.date), revenueN: Number(s.revenue) }));
  const ordersToday = Number(k.orders_today ?? 0);
  const ordersYesterday = Number(k.orders_yesterday ?? 0);
  const delta = ordersYesterday ? Math.round(((ordersToday - ordersYesterday) / ordersYesterday) * 100) : null;
  const totalMix = data.payment_mix.reduce((a, p) => a + Number(p.amount), 0);

  const attention = [
    { label: t("pendingPartners"), n: k.pending_businesses, to: "/partners", icon: ChefHat },
    { label: t("pendingDrivers"), n: k.pending_drivers, to: "/drivers", icon: Bike },
    { label: t("pendingPayouts"), n: k.pending_withdrawals, to: "/payouts", icon: Wallet },
    { label: t("openTickets"), n: k.open_tickets, to: "/support", icon: Headphones },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[28px] font-extrabold tracking-tight">
            {greeting}
            {name && `, ${name}`}
          </h1>
          <p className="mt-1 text-sm text-ink-3">{t("todayAtGlance")}</p>
        </div>
        <Segmented
          value={days}
          onChange={setDays}
          options={(["7", "14", "30"] as const).map((d) => ({ value: d, label: t("lastNDays", { n: d }) }))}
        />
      </div>

      {/* Headline numbers */}
      <div className="grid grid-cols-2 gap-4 xl:grid-cols-4">
        <Stat
          label={t("ordersToday")}
          value={ordersToday}
          sub={
            delta != null && (
              <span className={delta >= 0 ? "inline-flex items-center gap-0.5 font-semibold text-emerald-700" : "inline-flex items-center gap-0.5 font-semibold text-red-600"}>
                {delta >= 0 ? <ArrowUpRight className="h-3.5 w-3.5" /> : <ArrowDownRight className="h-3.5 w-3.5" />}
                {Math.abs(delta)}% <span className="font-normal text-ink-3">{t("vsYesterday")}</span>
              </span>
            )
          }
        />
        <Stat label={t("revenueToday")} value={money(k.revenue_today as string, lang)} sub={`${t("commission")}: ${money(k.commission_period as string, lang)} · ${t("lastNDays", { n: days })}`} />
        <Stat
          label={t("activeOrders")}
          value={k.active_orders ?? 0}
          sub={Number(k.awaiting_payment) > 0 ? `${k.awaiting_payment} ${t("awaitingPayment").toLowerCase()}` : undefined}
        />
        <Stat label={t("onlineDrivers")} value={k.online_drivers ?? 0} sub={`${k.open_restaurants ?? 0} ${t("openRestaurants").toLowerCase()}`} />
      </div>

      {/* Attention strip */}
      {attention.some((a) => Number(a.n) > 0) && (
        <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
          {attention.map((a) => (
            <Link
              key={a.to}
              to={a.to}
              className="group flex items-center gap-3 rounded-2xl border border-line bg-white px-4 py-3 shadow-card transition hover:border-ink"
            >
              <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-canvas text-ink-2">
                <a.icon className="h-[18px] w-[18px]" />
              </span>
              <span className="min-w-0 flex-1 truncate text-sm font-medium text-ink-2">{a.label}</span>
              <span className="text-lg font-extrabold tabular-nums">{a.n ?? 0}</span>
            </Link>
          ))}
        </div>
      )}

      <div className="grid gap-6 xl:grid-cols-3">
        {/* Revenue trend */}
        <Card className="xl:col-span-2">
          <div className="mb-4 flex items-start justify-between gap-4">
            <div>
              <h2 className="text-base font-bold">{t("revenueTrend")}</h2>
              <p className="text-2xl font-extrabold tabular-nums">{money(k.revenue_period as string, lang)}</p>
            </div>
            <Segmented
              value={view}
              onChange={setView}
              options={[
                { value: "chart", label: t("showChart") },
                { value: "table", label: t("showTable") },
              ]}
            />
          </div>
          {view === "chart" ? (
            <div className="h-64">
              <ResponsiveContainer>
                <AreaChart data={series} margin={{ left: 0, right: 8, top: 8, bottom: 0 }}>
                  <defs>
                    <linearGradient id="rev" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="0%" stopColor={SERIES_1} stopOpacity={0.18} />
                      <stop offset="100%" stopColor={SERIES_1} stopOpacity={0} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid vertical={false} stroke={GRID} />
                  <XAxis dataKey="label" tickLine={false} axisLine={false} tick={{ fill: AXIS, fontSize: 12 }} minTickGap={24} />
                  <YAxis tickLine={false} axisLine={false} tick={{ fill: AXIS, fontSize: 12 }} width={48} tickFormatter={(v) => compact(v)} />
                  <Tooltip
                    cursor={{ stroke: AXIS, strokeDasharray: "3 3" }}
                    content={<ChartTooltip fmt={(v) => money(v, lang)} />}
                  />
                  <Area type="monotone" dataKey="revenueN" name={t("revenue")} stroke={SERIES_1} strokeWidth={2} fill="url(#rev)" activeDot={{ r: 5, strokeWidth: 2, stroke: "#fff" }} />
                </AreaChart>
              </ResponsiveContainer>
            </div>
          ) : (
            <div className="max-h-64 overflow-y-auto">
              <table className="w-full text-sm">
                <thead className="sticky top-0 bg-white text-left text-xs uppercase text-ink-3">
                  <tr>
                    <th className="py-2">{t("date")}</th>
                    <th className="py-2 text-right">{t("orders")}</th>
                    <th className="py-2 text-right">{t("delivered")}</th>
                    <th className="py-2 text-right">{t("cancelled")}</th>
                    <th className="py-2 text-right">{t("revenue")}</th>
                  </tr>
                </thead>
                <tbody className="tabular-nums">
                  {[...series].reverse().map((s) => (
                    <tr key={s.date} className="border-t border-line">
                      <td className="py-2">{s.label}</td>
                      <td className="py-2 text-right">{s.orders}</td>
                      <td className="py-2 text-right">{s.delivered}</td>
                      <td className="py-2 text-right">{s.cancelled}</td>
                      <td className="py-2 text-right">{money(s.revenue, lang)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </Card>

        {/* Live pipeline */}
        <Card>
          <div className="mb-4 flex items-center justify-between">
            <h2 className="text-base font-bold">{t("liveStatus")}</h2>
            <Link to="/orders?status=active" className="text-sm font-semibold text-ink-3 hover:text-ink">
              {t("viewAll")}
            </Link>
          </div>
          {data.status_breakdown.length === 0 ? (
            <p className="py-10 text-center text-sm text-ink-3">{t("empty")}</p>
          ) : (
            <ul className="space-y-2.5">
              {data.status_breakdown.map((s) => (
                <li key={s.status} className="flex items-center justify-between">
                  <StatusBadge status={s.status} />
                  <span className="text-sm font-bold tabular-nums">{s.count}</span>
                </li>
              ))}
            </ul>
          )}
          <div className="mt-5 grid grid-cols-2 gap-3 border-t border-line pt-4">
            <div>
              <p className="flex items-center gap-1 text-xs font-semibold text-ink-3">
                <Clock className="h-3.5 w-3.5" /> {t("avgDelivery")}
              </p>
              <p className="mt-1 text-xl font-extrabold tabular-nums">{k.avg_delivery_minutes != null ? `${k.avg_delivery_minutes} ${t("minutes")}` : "—"}</p>
            </div>
            <div>
              <p className="text-xs font-semibold text-ink-3">{t("cancellationRate")}</p>
              <p className="mt-1 text-xl font-extrabold tabular-nums">{k.cancellation_rate ?? 0}%</p>
            </div>
          </div>
        </Card>
      </div>

      <div className="grid gap-6 xl:grid-cols-3">
        {/* Orders per day: delivered vs cancelled */}
        <Card className="xl:col-span-2">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
            <h2 className="text-base font-bold">{t("ordersTrend")}</h2>
            <div className="flex items-center gap-4 text-xs font-medium text-ink-2">
              <span className="flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-sm" style={{ background: SERIES_1 }} /> {t("delivered")}
              </span>
              <span className="flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-sm" style={{ background: SERIES_2 }} /> {t("cancelled")}
              </span>
            </div>
          </div>
          <div className="h-56">
            <ResponsiveContainer>
              <BarChart data={series} barGap={2} margin={{ left: 0, right: 8, top: 8, bottom: 0 }}>
                <CartesianGrid vertical={false} stroke={GRID} />
                <XAxis dataKey="label" tickLine={false} axisLine={false} tick={{ fill: AXIS, fontSize: 12 }} minTickGap={24} />
                <YAxis allowDecimals={false} tickLine={false} axisLine={false} tick={{ fill: AXIS, fontSize: 12 }} width={32} />
                <Tooltip cursor={{ fill: "#F6F6F7" }} content={<ChartTooltip fmt={(v) => String(v)} />} />
                <Bar dataKey="delivered" name={t("delivered")} fill={SERIES_1} radius={[4, 4, 0, 0]} maxBarSize={18} />
                <Bar dataKey="cancelled" name={t("cancelled")} fill={SERIES_2} radius={[4, 4, 0, 0]} maxBarSize={18} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>

        {/* Payment mix */}
        <Card>
          <h2 className="mb-4 text-base font-bold">{t("paymentMix")}</h2>
          {data.payment_mix.length === 0 ? (
            <p className="py-10 text-center text-sm text-ink-3">{t("empty")}</p>
          ) : (
            <ul className="space-y-4">
              {data.payment_mix.map((p) => {
                const pct = totalMix ? Math.round((Number(p.amount) / totalMix) * 100) : 0;
                return (
                  <li key={p.method}>
                    <div className="mb-1.5 flex items-baseline justify-between text-sm">
                      <span className="font-semibold">{label(p.method)}</span>
                      <span className="tabular-nums text-ink-2">
                        {money(p.amount, lang)} · <span className="font-semibold text-ink">{pct}%</span>
                      </span>
                    </div>
                    <div className="h-2 overflow-hidden rounded-full bg-canvas">
                      <div className="h-full rounded-full" style={{ width: `${pct}%`, background: SERIES_1 }} />
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </Card>
      </div>

      <div className="grid gap-6 xl:grid-cols-3">
        <Card pad={false} className="xl:col-span-2">
          <div className="flex items-center justify-between px-5 pb-2 pt-5">
            <h2 className="text-base font-bold">{t("recentOrders")}</h2>
            <Link to="/orders" className="inline-flex items-center gap-1 text-sm font-semibold text-ink-3 hover:text-ink">
              {t("viewAll")} <ArrowRight className="h-4 w-4" />
            </Link>
          </div>
          <DataTable
            rows={data.recent_orders}
            onRowClick={(o) => navigate(`/orders?open=${o.id}`)}
            columns={[
              { key: "n", header: t("order"), render: (o) => <span className="font-semibold">#{o.order_number}</span> },
              { key: "c", header: t("customer"), render: (o) => o.customer_name },
              { key: "r", header: t("restaurant"), render: (o) => o.restaurant_name },
              { key: "s", header: t("status"), render: (o) => <StatusBadge status={o.status} /> },
              { key: "t", header: t("total"), align: "right", render: (o) => money(o.total_amount, lang) },
              { key: "a", header: "", render: (o) => <span className="text-xs text-ink-3">{timeAgo(o.created_at, lang)}</span> },
            ]}
          />
        </Card>
        <Card>
          <h2 className="mb-4 text-base font-bold">{t("topRestaurants")}</h2>
          {data.top_restaurants.length === 0 ? (
            <p className="py-10 text-center text-sm text-ink-3">{t("empty")}</p>
          ) : (
            <ol className="space-y-3">
              {data.top_restaurants.map((r, i) => (
                <li key={r.id} className="flex items-center gap-3">
                  <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-canvas text-xs font-bold text-ink-2">{i + 1}</span>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-semibold">{r.name}</p>
                    <p className="text-xs text-ink-3">
                      {r.orders} {t("orders").toLowerCase()}
                    </p>
                  </div>
                  <span className="text-sm font-bold tabular-nums">{money(r.revenue, lang)}</span>
                </li>
              ))}
            </ol>
          )}
        </Card>
      </div>
    </div>
  );
}

