import { useEffect, useState } from "react";
import { api } from "../api/client";
import { Avatar, Button, Card, DataTable, Input, PageHeader, Segmented, StatusBadge, useAction, useAsync, usePrompt } from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime } from "../lib/format";

export default function Users() {
  const { t, s, lang } = useI18n();
  const [role, setRole] = useState<"customer" | "business_owner" | "delivery_driver" | "super_admin" | "">("customer");
  const [q, setQ] = useState("");
  const [query, setQuery] = useState("");
  useEffect(() => {
    const id = setTimeout(() => setQuery(q), 300);
    return () => clearTimeout(id);
  }, [q]);
  const { data, error, loading, reload } = useAsync<any[]>(() => api(`/admin/users/?role=${role}&search=${encodeURIComponent(query)}`), [role, query]);
  const { busy, run } = useAction();
  const prompt = usePrompt();

  return (
    <>
      <PageHeader title={t("users")} subtitle={`${data?.length ?? 0}`} />
      <div className="mb-4 flex flex-wrap gap-3">
        <Segmented
          value={role}
          onChange={setRole}
          options={(["customer", "business_owner", "delivery_driver", "super_admin", ""] as const).map((r) => ({ value: r, label: r ? s(r) : t("all") }))}
        />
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
              render: (u) => (
                <div className="flex items-center gap-3">
                  <Avatar name={u.full_name} />
                  <div>
                    <p className="font-semibold">{u.full_name}</p>
                    <p className="text-xs text-ink-3">{u.email || u.phone}</p>
                  </div>
                </div>
              ),
            },
            { key: "p", header: t("phone"), render: (u) => <span className="tabular-nums">{u.phone}</span> },
            { key: "r", header: t("role"), render: (u) => s(u.role) },
            { key: "s", header: t("status"), render: (u) => <StatusBadge status={u.status} /> },
            { key: "j", header: t("joined"), render: (u) => <span className="text-xs text-ink-3">{dateTime(u.created_at, lang)}</span> },
            {
              key: "a",
              header: "",
              align: "right",
              render: (u) =>
                u.role === "super_admin" ? null : u.status === "suspended" ? (
                  <Button size="sm" loading={busy === u.id} onClick={async () => (await run(u.id, () => api(`/admin/users/${u.id}/activate/`, { body: {} }), t("done"))) && reload(true)}>
                    {t("activate")}
                  </Button>
                ) : (
                  <Button
                    size="sm"
                    variant="ghost"
                    className="text-red-600"
                    loading={busy === u.id}
                    onClick={async () => {
                      const reason = await prompt.ask(t("suspend"), t("suspendReason"));
                      if (reason === null) return;
                      if (await run(u.id, () => api(`/admin/users/${u.id}/suspend/`, { body: { reason } }), t("done"))) reload(true);
                    }}
                  >
                    {t("suspend")}
                  </Button>
                ),
            },
          ]}
        />
      </Card>
      {prompt.node}
    </>
  );
}
