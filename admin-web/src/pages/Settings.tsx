import { useState } from "react";
import { api } from "../api/client";
import { CrudSection } from "../components/Crud";
import { Card, DataTable, PageHeader, Segmented, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime } from "../lib/format";

export default function Settings() {
  const { t, lang } = useI18n();
  const [tab, setTab] = useState<"settings" | "audit">("settings");
  const audit = useAsync<any[]>(() => (tab === "audit" ? api("/admin/audit-logs/") : Promise.resolve([])), [tab]);
  return (
    <>
      <PageHeader title={t("settings")} />
      <div className="mb-5">
        <Segmented
          value={tab}
          onChange={setTab}
          options={[
            { value: "settings", label: t("settings") },
            { value: "audit", label: t("auditLog") },
          ]}
        />
      </div>
      {tab === "settings" ? (
        <CrudSection<any>
          endpoint="/admin/settings/"
          createLabel={t("newSetting")}
          defaults={{ value: {} }}
          columns={[
            { key: "k", header: t("key"), render: (s) => <span className="font-mono text-sm font-semibold">{s.key}</span> },
            { key: "v", header: t("value"), render: (s) => <code className="block max-w-md truncate text-xs text-ink-2">{JSON.stringify(s.value)}</code> },
            { key: "d", header: t("description"), render: (s) => <span className="text-sm text-ink-3">{s.description}</span> },
          ]}
          fields={[
            { name: "key", label: t("key") },
            { name: "description", label: t("description") },
            { name: "value", label: t("value") + " (JSON)", type: "json" },
          ]}
        />
      ) : (
        <Card pad={false}>
          <DataTable
            rows={audit.data}
            loading={audit.loading}
            error={audit.error}
            onRetry={audit.reload}
            columns={[
              { key: "d", header: t("date"), render: (a) => <span className="text-xs text-ink-3">{dateTime(a.created_at, lang)}</span> },
              { key: "u", header: t("actor"), render: (a) => <span className="font-medium">{a.actor}</span> },
              { key: "a", header: t("action"), render: (a) => <span className="font-mono text-xs">{a.action}</span> },
              { key: "r", header: t("type"), render: (a) => <span className="text-xs text-ink-3">{a.resource_type} {a.resource_id && `· ${a.resource_id.slice(0, 8)}`}</span> },
              { key: "i", header: "IP", render: (a) => <span className="font-mono text-xs text-ink-3">{a.ip_address ?? "—"}</span> },
            ]}
          />
        </Card>
      )}
    </>
  );
}
