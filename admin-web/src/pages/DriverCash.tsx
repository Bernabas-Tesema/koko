import { useState } from "react";
import { api } from "../api/client";
import { Avatar, Badge, Button, Card, DataTable, Field, Input, Modal, PageHeader, StatusBadge, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { money } from "../lib/format";

export default function DriverCash() {
  const { t, lang } = useI18n();
  const { data, error, loading, reload } = useAsync<any[]>(() => api("/admin/driver-cash/"), []);
  const [target, setTarget] = useState<any | null>(null);
  const [amount, setAmount] = useState("");
  const { busy, run } = useAction();
  const owed = (data ?? []).reduce((a, d) => a + Math.max(0, -Number(d.balance)), 0);

  return (
    <>
      <PageHeader title={t("driverCash")} subtitle={`${t("owesKoko")}: ${money(owed, lang)}`} />
      <Card pad={false}>
        <DataTable
          rows={data}
          rowKey={(d) => d.driver_id}
          loading={loading}
          error={error}
          onRetry={reload}
          columns={[
            {
              key: "n",
              header: t("driver"),
              render: (d) => (
                <div className="flex items-center gap-3">
                  <Avatar name={d.name} />
                  <div>
                    <p className="font-semibold">{d.name}</p>
                    <p className="text-xs text-ink-3">{d.phone}</p>
                  </div>
                </div>
              ),
            },
            { key: "s", header: t("status"), render: (d) => <StatusBadge status={d.status} /> },
            { key: "dl", header: t("deliveries"), align: "right", render: (d) => d.total_deliveries },
            {
              key: "b",
              header: t("balance"),
              align: "right",
              render: (d) =>
                Number(d.balance) < 0 ? (
                  <Badge tone="red">
                    {t("owesKoko")} {money(-Number(d.balance), lang)}
                  </Badge>
                ) : (
                  <span className="font-semibold text-emerald-700">{money(d.balance, lang)}</span>
                ),
            },
            {
              key: "a",
              header: "",
              align: "right",
              render: (d) =>
                Number(d.balance) < 0 && (
                  <Button
                    size="sm"
                    onClick={() => {
                      setTarget(d);
                      setAmount(String(-Number(d.balance)));
                    }}
                  >
                    {t("recordHandover")}
                  </Button>
                ),
            },
          ]}
        />
      </Card>
      <Modal
        open={!!target}
        onClose={() => setTarget(null)}
        title={t("recordHandover")}
        footer={
          <>
            <Button onClick={() => setTarget(null)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              loading={busy === "h"}
              onClick={async () => {
                if (await run("h", () => api("/admin/driver-cash/", { body: { driver_id: target.driver_id, amount } }), t("done"))) {
                  setTarget(null);
                  reload(true);
                }
              }}
            >
              {t("confirm")}
            </Button>
          </>
        }
      >
        <p className="mb-4 text-sm text-ink-3">{t("handoverHint")}</p>
        <Field label={`${t("amount")} — ${target?.name ?? ""}`}>
          <Input type="number" min="0" step="0.01" value={amount} onChange={(e) => setAmount(e.target.value)} />
        </Field>
      </Modal>
    </>
  );
}
