import { useEffect, useState } from "react";
import { useSearchParams } from "react-router-dom";
import { Bike, Phone, RefreshCw, Store, Undo2, User, XCircle } from "lucide-react";
import { api } from "../api/client";
import {
  Avatar,
  Badge,
  Button,
  Card,
  DataTable,
  Drawer,
  Field,
  Input,
  Modal,
  PageHeader,
  Segmented,
  Select,
  Spinner,
  StatusBadge,
  useAction,
  useAsync,
  usePrompt,
} from "../components/ui";
import { useI18n } from "../i18n";
import { classNames, dateTime, money, timeAgo } from "../lib/format";
import { payStatus } from "../lib/format";

const FILTERS = ["active", "pending", "awaiting_payment", "delivered", "cancelled", ""] as const;
type Filter = (typeof FILTERS)[number];

export default function Orders() {
  const { t, s, lang } = useI18n();
  const [params, setParams] = useSearchParams();
  const [filter, setFilter] = useState<Filter>((params.get("status") as Filter) ?? "active");
  const [search, setSearch] = useState(params.get("search") ?? "");
  const [query, setQuery] = useState(search);
  const openId = params.get("open");

  useEffect(() => {
    const id = setTimeout(() => setQuery(search), 300);
    return () => clearTimeout(id);
  }, [search]);
  useEffect(() => {
    if (params.get("search") !== null) setSearch(params.get("search") ?? "");
  }, [params]);

  const { data, error, loading, reload } = useAsync<any[]>(
    () => api(`/admin/orders/?status=${filter}&search=${encodeURIComponent(query)}`),
    [filter, query],
    15000,
  );

  const setOpen = (id: string | null) => {
    const next = new URLSearchParams(params);
    if (id) next.set("open", id);
    else next.delete("open");
    setParams(next, { replace: true });
  };

  return (
    <>
      <PageHeader
        title={t("orders")}
        subtitle={t("autoRefresh") + " · 15s"}
        actions={
          <Button icon={<RefreshCw className="h-4 w-4" />} onClick={() => reload()}>
            {t("refresh")}
          </Button>
        }
      />
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <Segmented
          value={filter}
          onChange={setFilter}
          options={FILTERS.map((f) => ({ value: f, label: f === "" ? t("all") : f === "active" ? t("active") : s(f) }))}
        />
        <Input className="max-w-xs" placeholder={t("search") + "…"} value={search} onChange={(e) => setSearch(e.target.value)} />
      </div>
      <Card pad={false}>
        <DataTable
          rows={data}
          loading={loading}
          error={error}
          onRetry={reload}
          onRowClick={(o) => setOpen(o.id)}
          columns={[
            {
              key: "n",
              header: t("order"),
              render: (o) => (
                <div>
                  <p className="font-semibold">#{o.order_number}</p>
                  <p className="text-xs text-ink-3">{timeAgo(o.created_at, lang)}</p>
                </div>
              ),
            },
            {
              key: "c",
              header: t("customer"),
              render: (o) => (
                <div>
                  <p className="font-medium">{o.customer_name}</p>
                  <p className="text-xs text-ink-3">{o.customer_phone}</p>
                </div>
              ),
            },
            { key: "r", header: t("restaurant"), render: (o) => o.restaurant_name },
            { key: "d", header: t("driver"), render: (o) => o.driver_name ?? <span className="text-ink-4">{t("noDriver")}</span> },
            { key: "s", header: t("status"), render: (o) => <StatusBadge status={o.status} /> },
            {
              key: "p",
              header: t("payment"),
              render: (o) => (
                <span className="text-xs">
                  <span className="font-semibold">{s(o.payment_method)}</span> · <span className="text-ink-3">{s(payStatus(o.payment_status))}</span>
                </span>
              ),
            },
            { key: "t", header: t("total"), align: "right", render: (o) => <span className="font-semibold">{money(o.total_amount, lang)}</span> },
          ]}
        />
      </Card>
      <Drawer open={!!openId} onClose={() => setOpen(null)} title={t("order")}>
        {openId && <OrderDetail id={openId} onChanged={() => reload(true)} />}
      </Drawer>
    </>
  );
}

const ADMIN_STATUSES = [
  "pending",
  "accepted",
  "preparing",
  "ready",
  "driver_accepted",
  "picked_up",
  "on_the_way",
  "delivered",
] as const;

function OrderDetail({ id, onChanged }: { id: string; onChanged: () => void }) {
  const { t, s, lang } = useI18n();
  const { data: o, loading, reload } = useAsync<any>(() => api(`/admin/orders/${id}/`), [id], 10000);
  const { busy, run } = useAction();
  const prompt = usePrompt();
  const [refundOpen, setRefundOpen] = useState(false);
  const [assignOpen, setAssignOpen] = useState(false);
  const [refundAmount, setRefundAmount] = useState("");
  const [driverId, setDriverId] = useState("");
  const drivers = useAsync<any>(() => (assignOpen ? api("/admin/live/") : Promise.resolve(null)), [assignOpen]);

  if (loading && !o) return <Spinner label={t("loading")} />;
  if (!o) return null;
  const done = () => {
    reload(true);
    onChanged();
  };
  const terminal = ["delivered", "cancelled", "rejected", "refunded"].includes(o.status);
  const refundable = o.payment?.status === "paid" && o.payment?.method !== "cod";

  const setStatus = async (status: string) => {
    let note = "";
    if (status === "cancelled") {
      const r = await prompt.ask(t("cancelOrder"), t("reason"));
      if (r === null) return;
      note = r;
    }
    await run("status", () => api(`/admin/orders/${id}/`, { method: "PATCH", body: { status, note } }), t("done"));
    done();
  };

  const rows: [string, string][] = [
    [t("subtotal"), money(o.subtotal, lang)],
    ...(Number(o.discount_amount) ? ([[t("discount"), "−" + money(o.discount_amount, lang)]] as [string, string][]) : []),
    [t("deliveryFee"), money(o.delivery_fee, lang)],
    [t("serviceFee"), money(o.service_fee, lang)],
    [t("tax"), money(o.tax_amount, lang)],
  ];

  return (
    <div className="space-y-6 p-6">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <p className="text-2xl font-extrabold tracking-tight">#{o.order_number}</p>
          <p className="mt-0.5 text-sm text-ink-3">
            {t("placed")} {dateTime(o.created_at, lang)}
          </p>
        </div>
        <StatusBadge status={o.status} />
      </div>

      {/* People */}
      <div className="grid gap-3 sm:grid-cols-3">
        {[
          { icon: User, label: t("customer"), name: o.customer_name, phone: o.customer_phone },
          { icon: Store, label: t("restaurant"), name: o.restaurant_name, phone: o.restaurant_phone },
          { icon: Bike, label: t("driver"), name: o.driver_name ?? t("noDriver"), phone: o.driver_phone },
        ].map((p) => (
          <div key={p.label} className="rounded-2xl bg-canvas p-3.5">
            <p className="flex items-center gap-1.5 text-xs font-semibold text-ink-3">
              <p.icon className="h-3.5 w-3.5" /> {p.label}
            </p>
            <p className="mt-1.5 truncate text-sm font-bold">{p.name}</p>
            {p.phone && (
              <a href={`tel:${p.phone}`} className="mt-0.5 inline-flex items-center gap-1 text-xs font-medium text-ink-2 hover:underline">
                <Phone className="h-3 w-3" /> {p.phone}
              </a>
            )}
          </div>
        ))}
      </div>

      <div className="rounded-2xl border border-line p-4">
        <p className="text-xs font-semibold text-ink-3">{t("deliveryAddress")}</p>
        <p className="mt-1 text-sm font-medium">{o.delivery_address}</p>
        {o.notes && <p className="mt-2 rounded-xl bg-amber-50 px-3 py-2 text-sm text-amber-900">“{o.notes}”</p>}
        <div className="mt-3 flex gap-6 text-sm">
          <span>
            <span className="text-ink-3">{t("deliveryPin")}:</span> <span className="font-mono font-bold tracking-widest">{o.delivery_pin ?? "—"}</span>
          </span>
          <span>
            <span className="text-ink-3">{t("payment")}:</span> <span className="font-semibold">{s(o.payment?.method)}</span> · {s(payStatus(o.payment?.status))}
          </span>
        </div>
      </div>

      {/* Items + totals */}
      <div>
        <h3 className="mb-2 text-sm font-bold">{t("items")}</h3>
        <ul className="divide-y divide-line rounded-2xl border border-line">
          {o.items.map((i: any) => (
            <li key={i.id} className="flex items-center justify-between px-4 py-3 text-sm">
              <span>
                <span className="mr-2 inline-flex h-6 min-w-6 items-center justify-center rounded-md bg-canvas px-1.5 text-xs font-bold">{i.quantity}×</span>
                {i.food_name}
              </span>
              <span className="tabular-nums">{money(i.line_total, lang)}</span>
            </li>
          ))}
        </ul>
        <dl className="mt-3 space-y-1.5 px-1 text-sm">
          {rows.map(([k, v]) => (
            <div key={k} className="flex justify-between text-ink-2">
              <dt>{k}</dt>
              <dd className="tabular-nums">{v}</dd>
            </div>
          ))}
          <div className="flex justify-between border-t border-line pt-2 text-base font-extrabold">
            <dt>{t("total")}</dt>
            <dd className="tabular-nums">{money(o.total_amount, lang)}</dd>
          </div>
        </dl>
      </div>

      {o.status === "delivered" && (
        <div className="rounded-2xl bg-canvas p-4">
          <h3 className="mb-2 text-sm font-bold">{t("payoutSplit")}</h3>
          <div className="grid grid-cols-3 gap-3 text-sm">
            <div>
              <p className="text-xs text-ink-3">{t("restaurantPayout")}</p>
              <p className="font-bold tabular-nums">{money(o.restaurant_payout, lang)}</p>
            </div>
            <div>
              <p className="text-xs text-ink-3">{t("driverPayout")}</p>
              <p className="font-bold tabular-nums">{money(o.driver_payout, lang)}</p>
            </div>
            <div>
              <p className="text-xs text-ink-3">{t("commission")}</p>
              <p className="font-bold tabular-nums">{money(o.platform_commission, lang)}</p>
            </div>
          </div>
        </div>
      )}

      {o.cancellation_reason && (
        <div className="rounded-2xl bg-red-50 p-4 text-sm text-red-800">
          <p className="font-semibold">
            {t("cancelledBy")}: {s(o.cancelled_by || "system")}
          </p>
          <p className="mt-1">{o.cancellation_reason}</p>
        </div>
      )}

      {/* Timeline */}
      <div>
        <h3 className="mb-3 text-sm font-bold">{t("timeline")}</h3>
        <ol className="relative ml-2 border-l-2 border-line">
          {o.status_history.map((h: any, i: number) => (
            <li key={h.id} className="mb-4 ml-5 last:mb-0">
              <span
                className={classNames(
                  "absolute -left-[7px] mt-1 h-3 w-3 rounded-full ring-4 ring-white",
                  i === o.status_history.length - 1 ? "bg-brand" : "bg-zinc-300",
                )}
              />
              <p className="text-sm font-semibold">{s(h.status)}</p>
              <p className="text-xs text-ink-3">
                {dateTime(h.created_at, lang)}
                {h.changed_by_name && ` · ${h.changed_by_name}`}
              </p>
              {h.note && <p className="mt-0.5 text-xs text-ink-2">{h.note}</p>}
            </li>
          ))}
        </ol>
      </div>

      {/* Actions */}
      <div className="sticky bottom-0 -mx-6 -mb-6 flex flex-wrap gap-2 border-t border-line bg-white px-6 py-4">
        {!terminal && (
          <Select className="w-auto" value="" onChange={(e) => e.target.value && setStatus(e.target.value)} disabled={busy === "status"}>
            <option value="">{t("forceStatus")}…</option>
            {ADMIN_STATUSES.filter((x) => x !== o.status).map((x) => (
              <option key={x} value={x}>
                {s(x)}
              </option>
            ))}
          </Select>
        )}
        {!terminal && !o.driver && ["accepted", "preparing", "ready"].includes(o.status) && (
          <Button icon={<Bike className="h-4 w-4" />} onClick={() => setAssignOpen(true)}>
            {t("assignDriver")}
          </Button>
        )}
        {refundable && (
          <Button icon={<Undo2 className="h-4 w-4" />} onClick={() => setRefundOpen(true)}>
            {t("refundOrder")}
          </Button>
        )}
        {!terminal && (
          <Button variant="danger" className="ml-auto" icon={<XCircle className="h-4 w-4" />} loading={busy === "status"} onClick={() => setStatus("cancelled")}>
            {t("cancelOrder")}
          </Button>
        )}
      </div>

      <Modal
        open={refundOpen}
        onClose={() => setRefundOpen(false)}
        title={t("refundOrder")}
        footer={
          <>
            <Button onClick={() => setRefundOpen(false)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              loading={busy === "refund"}
              onClick={async () => {
                const ok = await run(
                  "refund",
                  () => api(`/admin/orders/${id}/refund/`, { body: { amount: refundAmount || null, reason: "Admin refund" } }),
                  t("done"),
                );
                if (ok) {
                  setRefundOpen(false);
                  done();
                }
              }}
            >
              {t("refundOrder")}
            </Button>
          </>
        }
      >
        <Field label={t("refundAmount")} hint={`${t("total")}: ${money(o.payment?.amount, lang)}`}>
          <Input type="number" min="0" step="0.01" value={refundAmount} onChange={(e) => setRefundAmount(e.target.value)} />
        </Field>
      </Modal>

      <Modal
        open={assignOpen}
        onClose={() => setAssignOpen(false)}
        title={t("assignDriver")}
        footer={
          <>
            <Button onClick={() => setAssignOpen(false)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              disabled={!driverId}
              loading={busy === "assign"}
              onClick={async () => {
                const ok = await run("assign", () => api(`/admin/orders/${id}/assign-driver/`, { body: { driver_id: driverId } }), t("done"));
                if (ok) {
                  setAssignOpen(false);
                  done();
                }
              }}
            >
              {t("assignDriver")}
            </Button>
          </>
        }
      >
        <p className="mb-3 text-sm text-ink-3">{t("chooseDriver")}</p>
        {drivers.loading ? (
          <Spinner />
        ) : (
          <div className="space-y-2">
            {(drivers.data?.drivers ?? []).map((d: any) => (
              <label
                key={d.id}
                className={classNames(
                  "flex cursor-pointer items-center gap-3 rounded-2xl border p-3",
                  driverId === d.id ? "border-ink bg-canvas" : "border-line",
                )}
              >
                <input type="radio" className="hidden" checked={driverId === d.id} onChange={() => setDriverId(d.id)} />
                <Avatar name={d.name} />
                <div className="flex-1">
                  <p className="text-sm font-semibold">{d.name}</p>
                  <p className="text-xs text-ink-3">
                    {s(d.vehicle_type)} · {d.phone}
                  </p>
                </div>
                {d.busy ? <Badge tone="amber">Busy</Badge> : <Badge tone="green">{s("online")}</Badge>}
              </label>
            ))}
            {!drivers.data?.drivers?.length && <p className="py-6 text-center text-sm text-ink-3">{t("empty")}</p>}
          </div>
        )}
      </Modal>
      {prompt.node}
    </div>
  );
}
