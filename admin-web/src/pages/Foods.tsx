import { useEffect, useState } from "react";
import { UtensilsCrossed } from "lucide-react";
import { api } from "../api/client";
import { Badge, Button, Card, DataTable, Field, Input, Modal, PageHeader, Select, Toggle, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { money } from "../lib/format";

export default function Foods() {
  const { t, lang } = useI18n();
  const [restaurant, setRestaurant] = useState("");
  const [q, setQ] = useState("");
  const [query, setQuery] = useState("");
  useEffect(() => {
    const id = setTimeout(() => setQuery(q), 300);
    return () => clearTimeout(id);
  }, [q]);
  const restaurants = useAsync<any[]>(() => api("/admin/restaurants/"), []);
  const { data, error, loading, reload, setData } = useAsync<any[]>(
    () => api(`/admin/foods/?restaurant=${restaurant}&search=${encodeURIComponent(query)}`),
    [restaurant, query],
  );
  const [editing, setEditing] = useState<any | null>(null);
  const { busy, run } = useAction();

  const patch = async (f: any, body: Record<string, unknown>) => {
    setData((rows) => rows?.map((x) => (x.id === f.id ? { ...x, ...body } : x)) ?? null);
    const ok = await run(f.id, () => api(`/admin/foods/${f.id}/`, { method: "PATCH", body }));
    if (!ok) reload(true);
  };

  return (
    <>
      <PageHeader title={t("menu")} subtitle={`${data?.length ?? 0}`} />
      <div className="mb-4 flex flex-wrap gap-3">
        <Select className="max-w-xs" value={restaurant} onChange={(e) => setRestaurant(e.target.value)}>
          <option value="">{t("all")} — {t("restaurants")}</option>
          {restaurants.data?.map((r) => (
            <option key={r.id} value={r.id}>
              {r.name}
            </option>
          ))}
        </Select>
        <Input className="max-w-xs" placeholder={t("search") + "…"} value={q} onChange={(e) => setQ(e.target.value)} />
      </div>
      <Card pad={false}>
        <DataTable
          rows={data}
          loading={loading}
          error={error}
          onRetry={reload}
          columns={[
            {
              key: "n",
              header: t("name"),
              render: (f) => (
                <button className="flex items-center gap-3 text-left" onClick={() => setEditing({ ...f })}>
                  {f.image ? (
                    <img src={f.image} alt="" className="h-11 w-11 rounded-xl object-cover" />
                  ) : (
                    <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-canvas text-ink-4">
                      <UtensilsCrossed className="h-5 w-5" />
                    </span>
                  )}
                  <span>
                    <span className="block font-semibold hover:underline">{f.name}</span>
                    <span className="text-xs text-ink-3">
                      {f.restaurant_name} · {f.category_name}
                    </span>
                  </span>
                </button>
              ),
            },
            {
              key: "p",
              header: t("price"),
              render: (f) =>
                f.discount_price ? (
                  <span>
                    <span className="font-semibold">{money(f.discount_price, lang)}</span>{" "}
                    <span className="text-xs text-ink-3 line-through">{money(f.price, lang)}</span>
                  </span>
                ) : (
                  <span className="font-semibold">{money(f.price, lang)}</span>
                ),
            },
            { key: "s", header: t("stock"), render: (f) => (f.stock == null ? "∞" : f.stock === 0 ? <Badge tone="red">{t("soldOut")}</Badge> : f.stock) },
            { key: "pop", header: t("popular"), render: (f) => <Toggle label={t("popular")} checked={f.is_popular} onChange={(v) => patch(f, { is_popular: v })} /> },
            { key: "av", header: t("available"), render: (f) => <Toggle label={t("available")} checked={f.is_available} onChange={(v) => patch(f, { is_available: v })} /> },
          ]}
        />
      </Card>
      <Modal
        open={!!editing}
        onClose={() => setEditing(null)}
        title={editing?.name ?? ""}
        footer={
          <>
            <Button
              variant="ghost"
              className="mr-auto text-red-600"
              onClick={async () => {
                if (!confirm(t("delete") + "?")) return;
                if (await run("del", () => api(`/admin/foods/${editing.id}/`, { method: "DELETE" }), t("done"))) {
                  setEditing(null);
                  reload(true);
                }
              }}
            >
              {t("delete")}
            </Button>
            <Button onClick={() => setEditing(null)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              loading={busy === "edit"}
              onClick={async () => {
                const body = {
                  name: editing.name,
                  description: editing.description,
                  price: editing.price,
                  discount_price: editing.discount_price || null,
                  stock: editing.stock === "" || editing.stock == null ? null : Number(editing.stock),
                };
                if (await run("edit", () => api(`/admin/foods/${editing.id}/`, { method: "PATCH", body }), t("done"))) {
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
            <Field label={t("description")}>
              <Input value={editing.description} onChange={(e) => setEditing({ ...editing, description: e.target.value })} />
            </Field>
            <div className="grid grid-cols-3 gap-3">
              <Field label={t("price")}>
                <Input type="number" value={editing.price} onChange={(e) => setEditing({ ...editing, price: e.target.value })} />
              </Field>
              <Field label={t("discountPrice")}>
                <Input type="number" value={editing.discount_price ?? ""} onChange={(e) => setEditing({ ...editing, discount_price: e.target.value })} />
              </Field>
              <Field label={t("stock")} hint="∞ = empty">
                <Input type="number" value={editing.stock ?? ""} onChange={(e) => setEditing({ ...editing, stock: e.target.value })} />
              </Field>
            </div>
          </div>
        )}
      </Modal>
    </>
  );
}
