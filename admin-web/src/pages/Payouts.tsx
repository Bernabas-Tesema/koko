import { useState } from "react";
import { api } from "../api/client";
import { Avatar, Button, Card, DataTable, PageHeader, Segmented, StatusBadge, useAction, useAsync, usePrompt } from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime, money } from "../lib/format";

export default function Payouts() {
  const { t, s, lang } = useI18n();
  const [status, setStatus] = useState<"pending" | "approved" | "paid" | "rejected" | "">("pending");
  const { data, error, loading, reload } = useAsync<any[]>(() => api(`/admin/withdrawals/?status=${status}`), [status]);
  const { busy, run } = useAction();
  const prompt = usePrompt();

  const act = async (w: any, action: "approve" | "pay" | "reject") => {
    let note = "";
    if (action === "reject") {
      const r = await prompt.ask(t("reject"), t("rejectReason"));
      if (r === null) return;
      note = r;
    }
    if (await run(w.id + action, () => api(`/admin/withdrawals/${w.id}/${action}/`, { body: { note } }), t("done"))) reload(true);
  };

  return (
    <>
      <PageHeader title={t("payouts")} />
      <div className="mb-4">
        <Segmented
          value={status}
          onChange={setStatus}
          options={(["pending", "approved", "paid", "rejected", ""] as const).map((v) => ({ value: v, label: v ? s(v) : t("all") }))}
        />
      </div>
      <Card pad={false}>
        <DataTable
          rows={data}
          loading={loading}
          error={error}
          onRetry={reload}
          columns={[
            {
              key: "u",
              header: t("name"),
              render: (w) => (
                <div className="flex items-center gap-3">
                  <Avatar name={w.user_name} />
                  <div>
                    <p className="font-semibold">{w.user_name}</p>
                    <p className="text-xs text-ink-3">
                      {s(w.user_role)} · {w.user_phone}
                    </p>
                  </div>
                </div>
              ),
            },
            {
              key: "b",
              header: t("bank"),
              render: (w) => (
                <div>
                  <p className="font-medium">{w.bank_name}</p>
                  <p className="font-mono text-xs text-ink-3">
                    {w.account_number} · {w.account_name}
                  </p>
                </div>
              ),
            },
            { key: "s", header: t("status"), render: (w) => <StatusBadge status={w.status} /> },
            { key: "d", header: t("created"), render: (w) => <span className="text-xs text-ink-3">{dateTime(w.created_at, lang)}</span> },
            { key: "a", header: t("amount"), align: "right", render: (w) => <span className="font-bold">{money(w.amount, lang)}</span> },
            {
              key: "x",
              header: "",
              align: "right",
              render: (w) => (
                <div className="flex justify-end gap-1.5">
                  {w.status === "pending" && (
                    <>
                      <Button size="sm" variant="primary" loading={busy === w.id + "approve"} onClick={() => act(w, "approve")}>
                        {t("approve")}
                      </Button>
                      <Button size="sm" loading={busy === w.id + "reject"} onClick={() => act(w, "reject")}>
                        {t("reject")}
                      </Button>
                    </>
                  )}
                  {w.status === "approved" && (
                    <Button size="sm" variant="dark" loading={busy === w.id + "pay"} onClick={() => act(w, "pay")}>
                      {t("markPaid")}
                    </Button>
                  )}
                </div>
              ),
            },
          ]}
        />
      </Card>
      {prompt.node}
    </>
  );
}
