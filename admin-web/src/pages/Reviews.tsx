import { useState } from "react";
import { Star, Trash2 } from "lucide-react";
import { api } from "../api/client";
import { Button, Card, DataTable, PageHeader, Segmented, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { timeAgo } from "../lib/format";

export default function Reviews() {
  const { t, s, lang } = useI18n();
  const { data, error, loading, reload } = useAsync<any[]>(() => api("/admin/reviews/"), []);
  const [kind, setKind] = useState<"" | "restaurant" | "driver">("");
  const [low, setLow] = useState<"all" | "low">("all");
  const { busy, run } = useAction();
  const rows = (data ?? []).filter((r) => (!kind || r.kind === kind) && (low === "all" || r.rating <= 2));

  return (
    <>
      <PageHeader title={t("reviews")} />
      <div className="mb-4 flex flex-wrap gap-3">
        <Segmented value={kind} onChange={setKind} options={[{ value: "", label: t("all") }, { value: "restaurant", label: t("restaurants") }, { value: "driver", label: t("drivers") }]} />
        <Segmented value={low} onChange={setLow} options={[{ value: "all", label: t("all") }, { value: "low", label: "★ ≤ 2" }]} />
      </div>
      <Card pad={false}>
        <DataTable
          rows={rows}
          loading={loading}
          error={error}
          onRetry={reload}
          rowKey={(r) => r.kind + r.id}
          columns={[
            {
              key: "r",
              header: t("rating"),
              render: (r) => (
                <span className="flex">
                  {[1, 2, 3, 4, 5].map((i) => (
                    <Star key={i} className={i <= r.rating ? "h-4 w-4 fill-amber-400 text-amber-400" : "h-4 w-4 text-zinc-300"} />
                  ))}
                </span>
              ),
            },
            {
              key: "t",
              header: t("name"),
              render: (r) => (
                <div>
                  <p className="font-semibold">{r.target}</p>
                  <p className="text-xs text-ink-3">{s(r.kind)}</p>
                </div>
              ),
            },
            { key: "c", header: t("description"), render: (r) => <p className="max-w-md text-sm text-ink-2">{r.comment || <span className="text-ink-4">—</span>}</p> },
            {
              key: "u",
              header: t("customer"),
              render: (r) => (
                <div>
                  <p className="text-sm">{r.customer}</p>
                  <p className="text-xs text-ink-3">
                    #{r.order_number} · {timeAgo(r.created_at, lang)}
                  </p>
                </div>
              ),
            },
            {
              key: "x",
              header: "",
              align: "right",
              render: (r) => (
                <Button
                  size="sm"
                  variant="ghost"
                  className="text-red-600"
                  loading={busy === r.id}
                  icon={<Trash2 className="h-3.5 w-3.5" />}
                  onClick={async () => confirm(`${t("delete")}?`) && (await run(r.id, () => api(`/admin/reviews/${r.kind}/${r.id}/`, { method: "DELETE" }), t("done"))) && reload(true)}
                />
              ),
            },
          ]}
        />
      </Card>
    </>
  );
}
