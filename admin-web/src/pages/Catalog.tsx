import { CrudSection } from "../components/Crud";
import { Badge, PageHeader } from "../components/ui";
import { useI18n } from "../i18n";

export default function Catalog() {
  const { t } = useI18n();
  return (
    <>
      <PageHeader title={t("categories")} />
      <CrudSection<any>
        endpoint="/admin/categories/"
        createLabel={t("newCategory")}
        defaults={{ is_active: true, sort_order: 0 }}
        columns={[
          { key: "n", header: t("name"), render: (c) => <span className="font-semibold">{c.name}</span> },
          { key: "a", header: t("nameAm"), render: (c) => c.name_am || "—" },
          { key: "s", header: "Slug", render: (c) => <span className="font-mono text-xs text-ink-3">{c.slug}</span> },
          { key: "o", header: t("sortOrder"), render: (c) => c.sort_order },
          { key: "x", header: t("status"), render: (c) => (c.is_active ? <Badge tone="green">{t("active")}</Badge> : <Badge>{t("hidden")}</Badge>) },
        ]}
        fields={[
          { name: "name", label: t("name") },
          { name: "name_am", label: t("nameAm") },
          { name: "description", label: t("description"), type: "textarea" },
          { name: "sort_order", label: t("sortOrder"), type: "number" },
          { name: "is_active", label: t("isActive"), type: "bool" },
        ]}
      />
    </>
  );
}
