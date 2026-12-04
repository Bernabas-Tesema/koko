import { useState } from "react";
import { Check, KeyRound, Plus, Star, X } from "lucide-react";
import { api } from "../api/client";
import {
  Avatar,
  Button,
  Card,
  DataTable,
  Field,
  Input,
  Modal,
  PageHeader,
  Segmented,
  Select,
  StatusBadge,
  useAction,
  useAsync,
  usePrompt,
  useToast,
} from "../components/ui";
import { useI18n } from "../i18n";
import { dateTime, reviewStatus } from "../lib/format";

const blank = {
  phone: "",
  full_name: "",
  email: "",
  national_id: "",
  vehicle_type: "motorcycle",
  plate_number: "",
  emergency_contact_name: "",
  emergency_contact_phone: "",
};

export default function Drivers() {
  const { t, s, lang } = useI18n();
  const [status, setStatus] = useState<"pending" | "online" | "offline" | "rejected" | "suspended" | "">("pending");
  const { data, error, loading, reload } = useAsync<any[]>(() => api(`/admin/drivers/?status=${status}`), [status], 20000);
  const { busy, run } = useAction();
  const prompt = usePrompt();
  const toast = useToast();
  const [form, setForm] = useState<typeof blank | null>(null);
  const [devCode, setDevCode] = useState<string | null>(null);

  const act = async (d: any, action: "approve" | "reject" | "suspend" | "activate") => {
    let body = {};
    if (action === "reject" || action === "suspend") {
      const reason = await prompt.ask(t(action), t(action === "reject" ? "rejectReason" : "suspendReason"));
      if (reason === null) return;
      body = { reason };
    }
    const url =
      action === "suspend" ? `/admin/users/${d.user.id}/suspend/` : action === "activate" ? `/admin/users/${d.user.id}/activate/` : `/admin/drivers/${d.id}/${action}/`;
    if (await run(d.id + action, () => api(url, { body }), t("done"))) reload(true);
  };

  return (
    <>
      <PageHeader
        title={t("drivers")}
        actions={
          <Button variant="dark" icon={<Plus className="h-4 w-4" />} onClick={() => setForm({ ...blank })}>
            {t("issueDriver")}
          </Button>
        }
      />
      <div className="mb-4">
        <Segmented
          value={status}
          onChange={setStatus}
          options={(["pending", "online", "offline", "rejected", "suspended", ""] as const).map((v) => ({ value: v, label: v ? s(reviewStatus(v)) : t("all") }))}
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
              key: "n",
              header: t("name"),
              render: (d) => (
                <div className="flex items-center gap-3">
                  <Avatar name={d.user.full_name} />
                  <div>
                    <p className="font-semibold">{d.user.full_name}</p>
                    <p className="text-xs text-ink-3">{d.user.phone}</p>
                  </div>
                </div>
              ),
            },
            {
              key: "v",
              header: t("vehicle"),
              render: (d) => (
                <div>
                  <p className="font-medium">{s(d.vehicle_type)}</p>
                  <p className="font-mono text-xs text-ink-3">{d.plate_number}</p>
                </div>
              ),
            },
            {
              key: "r",
              header: t("rating"),
              render: (d) => (
                <span className="inline-flex items-center gap-1">
                  <Star className="h-3.5 w-3.5 fill-amber-400 text-amber-400" /> {Number(d.rating).toFixed(1)}
                </span>
              ),
            },
            { key: "dl", header: t("deliveries"), align: "right", render: (d) => d.total_deliveries },
            { key: "s", header: t("status"), render: (d) => <StatusBadge status={reviewStatus(d.status)} /> },
            { key: "j", header: t("joined"), render: (d) => <span className="text-xs text-ink-3">{dateTime(d.created_at, lang)}</span> },
            {
              key: "a",
              header: "",
              align: "right",
              render: (d) => (
                <div className="flex justify-end gap-1.5">
                  {d.user.needs_password_setup && (
                    <Button
                      size="sm"
                      variant="ghost"
                      title={t("resendCode")}
                      loading={busy === d.id + "otp"}
                      icon={<KeyRound className="h-3.5 w-3.5" />}
                      onClick={() =>
                        run(d.id + "otp", async () => {
                          const r = await api<any>(`/admin/users/${d.user.id}/resend-activation/`, { body: {} });
                          toast(r.debug_code ? `${t("devCode")}: ${r.debug_code}` : t("activationSent"));
                        })
                      }
                    />
                  )}
                  {d.status === "pending" && (
                    <>
                      <Button size="sm" variant="primary" loading={busy === d.id + "approve"} icon={<Check className="h-3.5 w-3.5" />} onClick={() => act(d, "approve")}>
                        {t("approve")}
                      </Button>
                      <Button size="sm" loading={busy === d.id + "reject"} icon={<X className="h-3.5 w-3.5" />} onClick={() => act(d, "reject")}>
                        {t("reject")}
                      </Button>
                    </>
                  )}
                  {["online", "offline", "approved"].includes(d.status) && (
                    <Button size="sm" variant="ghost" className="text-red-600" loading={busy === d.id + "suspend"} onClick={() => act(d, "suspend")}>
                      {t("suspend")}
                    </Button>
                  )}
                  {["suspended", "rejected"].includes(d.status) && (
                    <Button size="sm" loading={busy === d.id + "activate"} onClick={() => act(d, d.status === "rejected" ? "approve" : "activate")}>
                      {t("activate")}
                    </Button>
                  )}
                </div>
              ),
            },
          ]}
        />
      </Card>

      <Modal
        open={!!form}
        onClose={() => setForm(null)}
        title={t("issueDriver")}
        wide
        footer={
          <>
            <Button onClick={() => setForm(null)}>{t("cancel")}</Button>
            <Button
              variant="dark"
              loading={busy === "issue"}
              onClick={async () => {
                let code: string | null = null;
                const ok = await run(
                  "issue",
                  async () => {
                    const r = await api<any>("/admin/drivers/issue/", { body: { ...form, email: form!.email || null, plate_number: form!.plate_number || "PENDING" } });
                    code = r.debug_code ?? null;
                  },
                  t("activationSent"),
                );
                if (ok) {
                  setForm(null);
                  setDevCode(code);
                  setStatus("pending");
                  reload(true);
                }
              }}
            >
              {t("create")}
            </Button>
          </>
        }
      >
        {form && (
          <div className="grid gap-4 sm:grid-cols-2">
            <Field label={t("name")}>
              <Input value={form.full_name} onChange={(e) => setForm({ ...form, full_name: e.target.value })} />
            </Field>
            <Field label={t("phone")}>
              <Input inputMode="tel" placeholder="09XXXXXXXX" value={form.phone} onChange={(e) => setForm({ ...form, phone: e.target.value })} />
            </Field>
            <Field label={t("vehicle")}>
              <Select value={form.vehicle_type} onChange={(e) => setForm({ ...form, vehicle_type: e.target.value })}>
                {["motorcycle", "bicycle", "car"].map((v) => (
                  <option key={v} value={v}>
                    {s(v)}
                  </option>
                ))}
              </Select>
            </Field>
            <Field label={t("plate")}>
              <Input value={form.plate_number} onChange={(e) => setForm({ ...form, plate_number: e.target.value })} />
            </Field>
            <Field label={t("nationalId")}>
              <Input value={form.national_id} onChange={(e) => setForm({ ...form, national_id: e.target.value })} />
            </Field>
            <Field label={t("email")}>
              <Input type="email" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} />
            </Field>
            <Field label={t("emergencyName")}>
              <Input value={form.emergency_contact_name} onChange={(e) => setForm({ ...form, emergency_contact_name: e.target.value })} />
            </Field>
            <Field label={t("emergencyPhone")}>
              <Input value={form.emergency_contact_phone} onChange={(e) => setForm({ ...form, emergency_contact_phone: e.target.value })} />
            </Field>
          </div>
        )}
      </Modal>
      <Modal open={!!devCode} onClose={() => setDevCode(null)} title={t("devCode")}>
        <p className="text-center font-mono text-4xl font-extrabold tracking-[0.4em]">{devCode}</p>
        <p className="mt-3 text-center text-sm text-ink-3">{t("activationSent")}</p>
      </Modal>
      {prompt.node}
    </>
  );
}
