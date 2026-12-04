import { useState } from "react";
import { Star } from "lucide-react";
import { api } from "../api/client";
import { Button, Card, DataTable, Field, Input, Modal, PageHeader, Segmented, Toggle, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { money } from "../lib/format";

export default function Restaurants() {
  const { t, lang } = useI18n();
  const { data, error, loading, reload, setData } = useAsync<any[]>(() => api("/admin/restaurants/"), []);
  const [filter, setFilter] = useState<"all" | "open" | "featured" | "hidden">("all");
  const [q, setQ] = useState("");
  const [editing, setEditing] = useState<any | null>(null);
  const { busy, run } = useAction();

  const patch = async (r: any, body: Record<string, unknown>) => {
    setData((rows) => rows?.map((x) => (x.id === r.id ? { ...x, ...body } : x)) ?? null);
    const ok = await run(r.id, () => api(`/admin/restaurants/${r.id}/`, { method: "PATCH", body }));
    if (!ok) reload(true);
  };

  const rows = (data ?? []).filter((r) => {
    if (q && !`${r.name} ${r.address} ${r.city}`.toLowerCase().includes(q.toLowerCase())) return false;
    if (filter === "open") return r.is_open;
    if (filter === "featured") return r.is_featured;
    if (filter === "hidden") return !r.is_active;
    return true;
  });

  return (
    <>
      <PageHeader title={t("restaurants")} subtitle={`${data?.length ?? 0} ${t("restaurants").toLowerCase()}`} />
      <div className="mb-4 flex flex-wrap gap-3">
        <Segmented
          value={filter}
          onChange={setFilter}
          options={[
            { value: "all", label: t("all") },
            { value: "open", label: t("open"), count: data?.filter((r) => r.is_open).length },
            { value: "featured", label: t("featured"), count: data?.filter((r) => r.is_featured).length },
            { value: "hidden", label: t("hidden"), count: data?.filter((r) => !r.is_active).length },
          ]}
        />
        <Input className="max-w-xs" placeholder={t("search") + "…"} value={q} onChange={(e) => setQ(e.target.value)} />
      </div>
      <Card pad={false}>
        <DataTable
          rows={rows}
          loading={loading}
          error={error}
          onRetry={reload}
          columns={[
            {
              key: "n",
              header: t("name"),
              render: (r) => (
                <button className="text-left" onClick={() => setEditing(r)}>
                  <p className="font-semibold hover:underline">{r.name}</p>
                  <p className="text-xs text-ink-3">
                    {r.address}, {r.city}
                  </p>
                </button>
              ),
            },
            {
              key: "rt",
              header: t("rating"),
              render: (r) => (
                <span className="inline-flex items-center gap-1 text-sm">
                  <Star className="h-3.5 w-3.5 fill-amber-400 text-amber-400" /> {Number(r.rating).toFixed(1)}
                  <span className="text-xs text-ink-3">({r.rating_count})</span>
                </span>
              ),
            },
            { key: "m", header: t("minOrder"), render: (r) => money(r.min_order_amount, lang) },
            { key: "p", header: t("prepTime"), render: (r) => `${r.avg_prep_time_minutes} ${t("minutes")}` },
            { key: "o", header: t("open"), render: (r) => <Toggle label={t("open")} checked={r.is_open} onChange={(v) => patch(r, { is_open: v })} /> },
            { key: "f", header: t("featured"), render: (r) => <Toggle label={t("featured")} checked={r.is_featured} onChange={(v) => patch(r, { is_featured: v })} /> },
            { key: "a", header: t("isActive"), render: (r) => <Toggle label={t("isActive")} checked={r.is_active} onChange={(v) => patch(r, { is_active: v })} /> },
          ]}
        />
      </Card>
      <Modal
        open={!!editing}
        onClose={() => setEditing(null)}
        title={editing?.name ?? ""}
        footer={
          <>
            <Button onClick={() => setEditing(null)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              loading={busy === "edit"}
              onClick={async () => {
                const ok = await run(
                  "edit",
                  () => api(`/admin/restaurants/${editing.id}/`, { method: "PATCH", body: { name: editing.name, city: editing.city } }),
                  t("done"),
                );
                if (ok) {
                  setEditing(null);
                  reload(true);
                }
              }}
            >
              {t("save")}
            </Button>
          </>
        }
      >
        {editing && (
          <div className="space-y-4">
            <Field label={t("name")}>
              <Input value={editing.name} onChange={(e) => setEditing({ ...editing, name: e.target.value })} />
            </Field>
            <Field label={t("city")}>
              <Input value={editing.city} onChange={(e) => setEditing({ ...editing, city: e.target.value })} />
            </Field>
            <div className="grid grid-cols-2 gap-3 rounded-2xl bg-canvas p-4 text-sm">
              <div>
                <p className="text-xs text-ink-3">{t("phone")}</p>
                <p className="font-semibold">{editing.phone || "—"}</p>
              </div>
              <div>
                <p className="text-xs text-ink-3">{t("radius")}</p>
                <p className="font-semibold">{editing.delivery_radius_km} km</p>
              </div>
            </div>
          </div>
        )}
      </Modal>
    </>
  );
}
