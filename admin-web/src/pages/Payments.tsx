import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { api } from "../api/client";
import { Badge, Card, DataTable, PageHeader, Segmented, StatusBadge, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime, money } from "../lib/format";
import { payStatus } from "../lib/format";

export default function Payments() {
  const { t, s, lang } = useI18n();
  const navigate = useNavigate();
  const [tab, setTab] = useState<"payments" | "transactions">("payments");
  const [status, setStatus] = useState("");
  const [method, setMethod] = useState("");
  const payments = useAsync<any[]>(() => (tab === "payments" ? api(`/admin/payments/?status=${status}&method=${method}`) : Promise.resolve([])), [tab, status, method]);
  const txs = useAsync<any[]>(() => (tab === "transactions" ? api("/admin/transactions/") : Promise.resolve([])), [tab]);

  const paid = (payments.data ?? []).filter((p) => p.status === "paid").reduce((a, p) => a + Number(p.amount), 0);

  return (
    <>
      <PageHeader title={t("payments")} />
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <Segmented
          value={tab}
          onChange={setTab}
          options={[
            { value: "payments", label: t("payments") },
            { value: "transactions", label: t("transactions") },
          ]}
        />
        {tab === "payments" && (
          <>
            <Segmented
              value={status}
              onChange={setStatus}
              options={["", "paid", "pending", "failed", "refunded"].map((v) => ({ value: v, label: v ? s(v) : t("all") }))}
            />
            <Segmented value={method} onChange={setMethod} options={["", "chapa", "cod"].map((v) => ({ value: v, label: v ? s(v) : t("all") }))} />
          </>
        )}
      </div>
      {tab === "payments" ? (
        <>
          <p className="mb-3 text-sm text-ink-3">
            {s("paid")}: <span className="font-bold text-ink">{money(paid, lang)}</span>
          </p>
          <Card pad={false}>
            <DataTable
              rows={payments.data}
              loading={payments.loading}
              error={payments.error}
              onRetry={payments.reload}
              onRowClick={(p) => navigate(`/orders?open=${p.order}`)}
              columns={[
                { key: "o", header: t("order"), render: (p) => <span className="font-semibold">#{p.order_number}</span> },
                { key: "c", header: t("customer"), render: (p) => p.customer_name },
                { key: "m", header: t("method"), render: (p) => <Badge tone={p.method === "cod" ? "gray" : "violet"} dot={false}>{s(p.method)}</Badge> },
                {
                  key: "s",
                  header: t("status"),
                  render: (p) => (
                    <div>
                      <StatusBadge status={payStatus(p.status)} />
                      {p.failure_reason && <p className="mt-1 max-w-[220px] truncate text-[11px] text-red-600" title={p.failure_reason}>{p.failure_reason}</p>}
                    </div>
                  ),
                },
                { key: "r", header: t("reference"), render: (p) => <span className="font-mono text-xs text-ink-3">{p.provider_reference || p.receipt_number || "—"}</span> },
                { key: "d", header: t("paidAt"), render: (p) => <span className="text-xs text-ink-3">{dateTime(p.paid_at ?? p.created_at, lang)}</span> },
                {
                  key: "a",
                  header: t("amount"),
                  align: "right",
                  render: (p) => (
                    <div>
                      <p className="font-semibold">{money(p.amount, lang)}</p>
                      {Number(p.refund_amount) > 0 && <p className="text-xs text-ink-3">−{money(p.refund_amount, lang)}</p>}
                    </div>
                  ),
                },
              ]}
            />
          </Card>
        </>
      ) : (
        <Card pad={false}>
          <DataTable
            rows={txs.data}
            loading={txs.loading}
            error={txs.error}
            onRetry={txs.reload}
            columns={[
              { key: "d", header: t("date"), render: (x) => <span className="text-xs text-ink-3">{dateTime(x.created_at, lang)}</span> },
              {
                key: "u",
                header: t("name"),
                render: (x) => (
                  <div>
                    <p className="font-medium">{x.user}</p>
                    <p className="text-xs text-ink-3">{x.phone}</p>
                  </div>
                ),
              },
              { key: "t", header: t("type"), render: (x) => s(x.tx_type) },
              { key: "r", header: t("reference"), render: (x) => <span className="font-mono text-xs">{x.reference || "—"}</span> },
              { key: "s", header: t("status"), render: (x) => <span className="text-xs text-ink-3">{x.status}</span> },
              {
                key: "a",
                header: t("amount"),
                align: "right",
                render: (x) => (
                  <span className={["withdrawal", "cash_collected", "commission"].includes(x.tx_type) ? "font-semibold text-red-600" : "font-semibold text-emerald-700"}>
                    {["withdrawal", "cash_collected", "commission"].includes(x.tx_type) ? "−" : "+"}
                    {money(x.amount, lang)}
                  </span>
                ),
              },
              { key: "b", header: t("balance"), align: "right", render: (x) => (x.balance_after != null ? money(x.balance_after, lang) : "—") },
            ]}
          />
        </Card>
      )}
    </>
  );
}
