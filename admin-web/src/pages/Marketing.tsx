import { useState } from "react";
import { Send } from "lucide-react";
import { api } from "../api/client";
import { CrudSection } from "../components/Crud";
import { Badge, Button, Card, Field, Input, PageHeader, Segmented, Select, Textarea, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime, money } from "../lib/format";

const now = new Date();
const inMonth = new Date(Date.now() + 30 * 86400000);

export default function Marketing() {
  const { t, s, lang } = useI18n();
  const [tab, setTab] = useState<"promotions" | "coupons" | "broadcast">("promotions");
  const restaurants = useAsync<any[]>(() => api("/admin/restaurants/"), []);
  const restaurantOptions = [{ value: "", label: t("all") }, ...(restaurants.data ?? []).map((r) => ({ value: r.id, label: r.name }))];
  const restaurantName = (id?: string | null) => restaurants.data?.find((r) => r.id === id)?.name ?? t("all");
  const live = (r: any) => r.is_active && new Date(r.starts_at) <= new Date() && new Date(r.ends_at) >= new Date();

  return (
    <>
      <PageHeader title={t("growth")} />
      <div className="mb-5">
        <Segmented
          value={tab}
          onChange={setTab}
          options={[
            { value: "promotions", label: t("promotions") },
            { value: "coupons", label: t("coupons") },
            { value: "broadcast", label: t("broadcast") },
          ]}
        />
      </div>
      {tab === "promotions" && (
        <CrudSection<any>
          endpoint="/admin/promotions/"
          createLabel={t("newPromotion")}
          defaults={{ is_active: true, starts_at: now.toISOString(), ends_at: inMonth.toISOString(), sort_order: 0, restaurant: "" }}
          columns={[
            {
              key: "t",
              header: t("title"),
              render: (p) => (
                <div>
                  <p className="font-semibold">{p.title}</p>
                  <p className="max-w-sm truncate text-xs text-ink-3">{p.description}</p>
                </div>
              ),
            },
            { key: "r", header: t("restaurant"), render: (p) => restaurantName(p.restaurant) },
            { key: "w", header: `${t("startsAt")} → ${t("endsAt")}`, render: (p) => <span className="text-xs text-ink-3">{dateTime(p.starts_at, lang)} → {dateTime(p.ends_at, lang)}</span> },
            { key: "s", header: t("status"), render: (p) => (live(p) ? <Badge tone="green">{t("active")}</Badge> : <Badge>{s("closed")}</Badge>) },
          ]}
          fields={[
            { name: "title", label: t("title"), span: 2 },
            { name: "description", label: t("description"), type: "textarea" },
            { name: "restaurant", label: t("restaurant"), type: "select", options: restaurantOptions },
            { name: "sort_order", label: t("sortOrder"), type: "number" },
            { name: "starts_at", label: t("startsAt"), type: "datetime" },
            { name: "ends_at", label: t("endsAt"), type: "datetime" },
            { name: "is_active", label: t("isActive"), type: "bool" },
          ]}
        />
      )}
      {tab === "coupons" && (
        <CrudSection<any>
          endpoint="/admin/coupons/"
          createLabel={t("newCoupon")}
          defaults={{ discount_type: "percent", discount_value: 10, min_order_amount: 0, is_active: true, starts_at: now.toISOString(), ends_at: inMonth.toISOString(), restaurant: "" }}
          columns={[
            { key: "c", header: t("code"), render: (c) => <span className="rounded-lg bg-canvas px-2 py-1 font-mono text-sm font-bold">{c.code}</span> },
            {
              key: "v",
              header: t("value"),
              render: (c) => (c.discount_type === "percent" ? `${Number(c.discount_value)}%` : money(c.discount_value, lang)) + (c.max_discount ? ` · max ${money(c.max_discount, lang)}` : ""),
            },
            { key: "m", header: t("minOrder"), render: (c) => money(c.min_order_amount, lang) },
            { key: "u", header: t("used"), render: (c) => `${c.used_count}${c.usage_limit ? ` / ${c.usage_limit}` : ""}` },
            { key: "r", header: t("restaurant"), render: (c) => restaurantName(c.restaurant) },
            { key: "s", header: t("status"), render: (c) => (live(c) ? <Badge tone="green">{t("active")}</Badge> : <Badge>{s("closed")}</Badge>) },
          ]}
          fields={[
            { name: "code", label: t("code") },
            { name: "description", label: t("description") },
            {
              name: "discount_type",
              label: t("discountType"),
              type: "select",
              options: [
                { value: "percent", label: t("percent") },
                { value: "fixed", label: t("fixed") },
              ],
            },
            { name: "discount_value", label: t("value"), type: "number" },
            { name: "min_order_amount", label: t("minOrder"), type: "number" },
            { name: "max_discount", label: t("maxDiscount"), type: "number" },
            { name: "usage_limit", label: t("usageLimit"), type: "number" },
            { name: "restaurant", label: t("restaurant"), type: "select", options: restaurantOptions },
            { name: "starts_at", label: t("startsAt"), type: "datetime" },
            { name: "ends_at", label: t("endsAt"), type: "datetime" },
            { name: "is_active", label: t("isActive"), type: "bool" },
          ]}
        />
      )}
      {tab === "broadcast" && <Broadcast />}
    </>
  );
}

function Broadcast() {
  const { t, s } = useI18n();
  const [form, setForm] = useState({ title: "", body: "", audience: "customer" });
  const [sent, setSent] = useState<number | null>(null);
  const { busy, run } = useAction();
  return (
    <div className="grid gap-6 lg:grid-cols-[1fr_340px]">
      <Card>
        <p className="mb-5 text-sm text-ink-3">{t("broadcastHint")}</p>
        <div className="space-y-4">
          <Field label={t("audience")}>
            <Select value={form.audience} onChange={(e) => setForm({ ...form, audience: e.target.value })}>
              {["customer", "business", "driver", "all"].map((a) => (
                <option key={a} value={a}>
                  {s(a)}
                </option>
              ))}
            </Select>
          </Field>
          <Field label={t("title")}>
            <Input maxLength={200} value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} />
          </Field>
          <Field label={t("body")}>
            <Textarea rows={4} value={form.body} onChange={(e) => setForm({ ...form, body: e.target.value })} />
          </Field>
          <Button
            variant="dark"
            icon={<Send className="h-4 w-4" />}
            disabled={!form.title || !form.body}
            loading={busy === "send"}
            onClick={async () => {
              let n = 0;
              const ok = await run("send", async () => {
                const r = await api<any>("/admin/broadcast/", { body: form });
                n = r.sent_count;
              });
              if (ok) {
                setSent(n);
                setForm({ ...form, title: "", body: "" });
              }
            }}
          >
            {t("send")}
          </Button>
          {sent != null && <p className="text-sm font-semibold text-emerald-700">{t("sent", { n: sent })}</p>}
        </div>
      </Card>
      {/* Phone preview */}
      <div className="mx-auto w-full max-w-[320px] rounded-[40px] bg-ink p-3 shadow-pop">
        <div className="rounded-[30px] bg-gradient-to-b from-zinc-700 to-zinc-900 px-3 pb-24 pt-10">
          <p className="mb-6 text-center text-5xl font-light text-white">9:41</p>
          <div className="rounded-2xl bg-white/90 p-3 backdrop-blur">
            <div className="flex items-center gap-2 text-[11px] font-semibold uppercase text-ink-3">
              <span className="flex h-5 w-5 items-center justify-center rounded-md bg-brand text-[10px] font-black text-black">K</span> KOKO · now
            </div>
            <p className="mt-1.5 text-sm font-bold text-ink">{form.title || t("title")}</p>
            <p className="text-[13px] leading-snug text-ink-2">{form.body || t("body")}</p>
          </div>
        </div>
      </div>
    </div>
  );
}
