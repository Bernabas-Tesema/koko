import { useState, type ReactNode } from "react";
import { Pencil, Plus, Trash2 } from "lucide-react";
import { api } from "../api/client";
import { useI18n } from "../i18n";
import { Button, Card, DataTable, Field, Input, Modal, Select, Textarea, Toggle, useAction, useAsync, type Column } from "./ui";

export interface CrudField {
  name: string;
  label: string;
  type?: "text" | "number" | "textarea" | "bool" | "select" | "datetime" | "json";
  options?: { value: string; label: string }[];
  required?: boolean;
  span?: 2;
  hint?: string;
}

const toLocalInput = (v?: string | null) => (v ? new Date(v).toISOString().slice(0, 16) : "");

/** Generic list + create/edit modal + delete for simple admin resources. */
export function CrudSection<T extends { id: string }>({
  endpoint,
  title,
  createLabel,
  columns,
  fields,
  defaults = {},
  extraActions,
}: {
  endpoint: string;
  title?: string;
  createLabel: string;
  columns: Column<T>[];
  fields: CrudField[];
  defaults?: Record<string, unknown>;
  extraActions?: ReactNode;
}) {
  const { t } = useI18n();
  const { data, error, loading, reload } = useAsync<T[]>(() => api(endpoint), [endpoint]);
  const [form, setForm] = useState<Record<string, any> | null>(null);
  const { busy, run } = useAction();

  const open = (row?: T) => {
    const base: Record<string, any> = row ? { ...row } : { ...defaults };
    for (const f of fields) {
      if (f.type === "datetime") base[f.name] = toLocalInput(base[f.name]);
      if (f.type === "json") base[f.name] = JSON.stringify(base[f.name] ?? {}, null, 2);
    }
    setForm(base);
  };

  const save = async () => {
    if (!form) return;
    const body: Record<string, unknown> = {};
    for (const f of fields) {
      let v = form[f.name];
      if (f.type === "number") v = v === "" || v == null ? null : Number(v);
      if (f.type === "datetime") v = v ? new Date(v).toISOString() : null;
      if (f.type === "json") {
        try {
          v = JSON.parse(v || "{}");
        } catch {
          v = String(v);
        }
      }
      if (f.type === "select" && v === "") v = null;
      body[f.name] = v;
    }
    const ok = await run(
      "save",
      () => (form.id ? api(`${endpoint}${form.id}/`, { method: "PATCH", body }) : api(endpoint, { body })),
      t("done"),
    );
    if (ok) {
      setForm(null);
      reload(true);
    }
  };

  const remove = async (row: T) => {
    if (!confirm(`${t("delete")}?`)) return;
    if (await run(row.id, () => api(`${endpoint}${row.id}/`, { method: "DELETE" }), t("done"))) reload(true);
  };

  return (
    <section className="space-y-3">
      <div className="flex flex-wrap items-center justify-between gap-3">
        {title && <h2 className="text-lg font-bold">{title}</h2>}
        <div className="ml-auto flex gap-2">
          {extraActions}
          <Button variant="dark" icon={<Plus className="h-4 w-4" />} onClick={() => open()}>
            {createLabel}
          </Button>
        </div>
      </div>
      <Card pad={false}>
        <DataTable
          rows={data}
          loading={loading}
          error={error}
          onRetry={reload}
          columns={[
            ...columns,
            {
              key: "_actions",
              header: "",
              align: "right",
              render: (row) => (
                <div className="flex justify-end gap-1">
                  <Button size="sm" variant="ghost" icon={<Pencil className="h-3.5 w-3.5" />} onClick={() => open(row)} aria-label={t("edit")} />
                  <Button
                    size="sm"
                    variant="ghost"
                    className="text-red-600"
                    loading={busy === row.id}
                    icon={<Trash2 className="h-3.5 w-3.5" />}
                    onClick={() => remove(row)}
                    aria-label={t("delete")}
                  />
                </div>
              ),
            },
          ]}
        />
      </Card>
      <Modal
        open={!!form}
        onClose={() => setForm(null)}
        title={form?.id ? t("edit") : createLabel}
        wide={fields.length > 4}
        footer={
          <>
            <Button onClick={() => setForm(null)}>{t("cancel")}</Button>
            <Button variant="dark" loading={busy === "save"} onClick={save}>
              {t("save")}
            </Button>
          </>
        }
      >
        {form && (
          <div className={fields.length > 4 ? "grid gap-4 sm:grid-cols-2" : "space-y-4"}>
            {fields.map((f) => (
              <div key={f.name} className={f.span === 2 || f.type === "textarea" || f.type === "json" ? "sm:col-span-2" : undefined}>
                {f.type === "bool" ? (
                  <label className="flex items-center justify-between rounded-xl border border-line px-3.5 py-2.5">
                    <span className="text-sm font-semibold text-ink-2">{f.label}</span>
                    <Toggle checked={!!form[f.name]} onChange={(v) => setForm({ ...form, [f.name]: v })} />
                  </label>
                ) : (
                  <Field label={f.label} hint={f.hint}>
                    {f.type === "textarea" || f.type === "json" ? (
                      <Textarea
                        className={f.type === "json" ? "font-mono text-xs" : undefined}
                        rows={f.type === "json" ? 6 : 3}
                        value={form[f.name] ?? ""}
                        onChange={(e) => setForm({ ...form, [f.name]: e.target.value })}
                      />
                    ) : f.type === "select" ? (
                      <Select value={form[f.name] ?? ""} onChange={(e) => setForm({ ...form, [f.name]: e.target.value })}>
                        {f.options?.map((o) => (
                          <option key={o.value} value={o.value}>
                            {o.label}
                          </option>
                        ))}
                      </Select>
                    ) : (
                      <Input
                        type={f.type === "number" ? "number" : f.type === "datetime" ? "datetime-local" : "text"}
                        step={f.type === "number" ? "any" : undefined}
                        required={f.required}
                        value={form[f.name] ?? ""}
                        onChange={(e) => setForm({ ...form, [f.name]: e.target.value })}
                      />
                    )}
                  </Field>
                )}
              </div>
            ))}
          </div>
        )}
      </Modal>
    </section>
  );
}
