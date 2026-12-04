import { CrudSection } from "../components/Crud";
import { Badge, PageHeader, useAsync } from "../components/ui";
import { api } from "../api/client";
import { useI18n } from "../i18n";
import { money } from "../lib/format";

export default function Zones() {
  const { t, lang } = useI18n();
  const cities = useAsync<any[]>(() => api("/admin/cities/"), []);
  const cityName = (id: string) => cities.data?.find((c) => c.id === id)?.name ?? "—";
  return (
    <>
      <PageHeader title={t("zones")} />
      <div className="space-y-10">
        <CrudSection<any>
          endpoint="/admin/cities/"
          title={t("city")}
          createLabel={t("newCity")}
          defaults={{ is_active: true, delivery_fee: 25 }}
          columns={[
            { key: "n", header: t("name"), render: (c) => <span className="font-semibold">{c.name}</span> },
            { key: "a", header: t("nameAm"), render: (c) => c.name_am || "—" },
            { key: "f", header: t("deliveryFee"), render: (c) => money(c.delivery_fee, lang) },
            { key: "s", header: t("status"), render: (c) => (c.is_active ? <Badge tone="green">{t("active")}</Badge> : <Badge>{t("hidden")}</Badge>) },
          ]}
          fields={[
            { name: "name", label: t("name") },
            { name: "name_am", label: t("nameAm") },
            { name: "delivery_fee", label: t("deliveryFee"), type: "number" },
            { name: "is_active", label: t("isActive"), type: "bool" },
          ]}
        />
        <CrudSection<any>
          endpoint="/admin/delivery-fees/"
          title={t("deliveryFee")}
          createLabel={t("newRule")}
          defaults={{ is_active: true, min_distance_km: 0, max_distance_km: 3, fee: 25, city: cities.data?.[0]?.id ?? "" }}
          columns={[
            { key: "c", header: t("city"), render: (r) => cityName(r.city) },
            { key: "d", header: `${t("fromKm")} → ${t("toKm")}`, render: (r) => `${Number(r.min_distance_km)} – ${Number(r.max_distance_km)} km` },
            { key: "f", header: t("fee"), render: (r) => <span className="font-semibold">{money(r.fee, lang)}</span> },
            { key: "s", header: t("status"), render: (r) => (r.is_active ? <Badge tone="green">{t("active")}</Badge> : <Badge>{t("hidden")}</Badge>) },
          ]}
          fields={[
            { name: "city", label: t("city"), type: "select", options: (cities.data ?? []).map((c) => ({ value: c.id, label: c.name })) },
            { name: "min_distance_km", label: t("fromKm"), type: "number" },
            { name: "max_distance_km", label: t("toKm"), type: "number" },
            { name: "fee", label: t("fee"), type: "number" },
            { name: "is_active", label: t("isActive"), type: "bool" },
          ]}
        />
      </div>
    </>
  );
}
