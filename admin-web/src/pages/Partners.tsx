import { useState } from "react";
import { Check, KeyRound, Plus, X } from "lucide-react";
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

const TYPES = ["restaurant", "cafe", "bakery", "fast_food", "coffee_shop"];
const blank = { phone: "", owner_name: "", business_name: "", business_type: "restaurant", email: "", tin_number: "", address: "Arba Minch" };

export default function Partners() {
  const { t, s, lang } = useI18n();
  const [status, setStatus] = useState<"pending" | "approved" | "rejected" | "suspended" | "">("pending");
  const { data, error, loading, reload } = useAsync<any[]>(() => api(`/admin/businesses/?status=${status}`), [status]);
  const { busy, run } = useAction();
  const prompt = usePrompt();
  const toast = useToast();
  const [form, setForm] = useState<typeof blank | null>(null);
  const [devCode, setDevCode] = useState<string | null>(null);

  const act = async (b: any, action: "approve" | "reject") => {
    let body = {};
    if (action === "reject") {
      const reason = await prompt.ask(t("reject"), t("rejectReason"));
      if (reason === null) return;
      body = { reason };
    }
    if (await run(b.id + action, () => api(`/admin/businesses/${b.id}/${action}/`, { body }), t("done"))) reload(true);
  };

  const resend = async (b: any) => {
    await run(b.id + "otp", async () => {
      const r = await api<any>(`/admin/users/${b.user.id}/resend-activation/`, { body: {} });
      toast(r.debug_code ? `${t("devCode")}: ${r.debug_code}` : t("activationSent"));
    });
  };

  return (
    <>
      <PageHeader
        title={t("partners")}
        actions={
          <Button variant="dark" icon={<Plus className="h-4 w-4" />} onClick={() => setForm({ ...blank })}>
            {t("issuePartner")}
          </Button>
        }
      />
      <div className="mb-4">
        <Segmented
          value={status}
          onChange={setStatus}
          options={(["pending", "approved", "rejected", "suspended", ""] as const).map((v) => ({ value: v, label: v ? s(reviewStatus(v)) : t("all") }))}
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
              key: "b",
              header: t("businessName"),
              render: (b) => (
                <div className="flex items-center gap-3">
                  <Avatar name={b.business_name} />
                  <div>
                    <p className="font-semibold">{b.business_name}</p>
                    <p className="text-xs text-ink-3">
                      {s(b.business_type)} · {b.address}
                    </p>
                  </div>
                </div>
              ),
            },
            {
              key: "o",
              header: t("ownerName"),
              render: (b) => (
                <div>
                  <p className="font-medium">{b.owner_name}</p>
                  <p className="text-xs text-ink-3">{b.user.phone}</p>
                </div>
              ),
            },
            { key: "tin", header: t("tin"), render: (b) => b.tin_number || "—" },
            {
              key: "s",
              header: t("status"),
              render: (b) => (
                <div>
                  <StatusBadge status={reviewStatus(b.approval_status)} />
                  {b.user.needs_password_setup && <p className="mt-1 text-[11px] text-amber-700">OTP · password not set</p>}
                </div>
              ),
            },
            { key: "j", header: t("joined"), render: (b) => <span className="text-xs text-ink-3">{dateTime(b.created_at, lang)}</span> },
            {
              key: "a",
              header: "",
              align: "right",
              render: (b) => (
                <div className="flex justify-end gap-1.5">
                  {b.user.needs_password_setup && (
                    <Button size="sm" variant="ghost" title={t("resendCode")} loading={busy === b.id + "otp"} onClick={() => resend(b)} icon={<KeyRound className="h-3.5 w-3.5" />} />
                  )}
                  {b.approval_status !== "approved" && (
                    <Button size="sm" variant="primary" loading={busy === b.id + "approve"} icon={<Check className="h-3.5 w-3.5" />} onClick={() => act(b, "approve")}>
                      {t("approve")}
                    </Button>
                  )}
                  {b.approval_status === "pending" && (
                    <Button size="sm" loading={busy === b.id + "reject"} icon={<X className="h-3.5 w-3.5" />} onClick={() => act(b, "reject")}>
                      {t("reject")}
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
        title={t("issuePartner")}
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
                    const r = await api<any>("/admin/businesses/issue/", { body: { ...form, email: form!.email || null } });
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
            <Field label={t("businessName")}>
              <Input value={form.business_name} onChange={(e) => setForm({ ...form, business_name: e.target.value })} />
            </Field>
            <Field label={t("businessType")}>
              <Select value={form.business_type} onChange={(e) => setForm({ ...form, business_type: e.target.value })}>
                {TYPES.map((x) => (
                  <option key={x} value={x}>
                    {x.replace("_", " ")}
                  </option>
                ))}
              </Select>
            </Field>
            <Field label={t("ownerName")}>
              <Input value={form.owner_name} onChange={(e) => setForm({ ...form, owner_name: e.target.value })} />
            </Field>
            <Field label={t("phone")}>
              <Input inputMode="tel" placeholder="09XXXXXXXX" value={form.phone} onChange={(e) => setForm({ ...form, phone: e.target.value })} />
            </Field>
            <Field label={t("email")}>
              <Input type="email" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} />
            </Field>
            <Field label={t("tin")}>
              <Input value={form.tin_number} onChange={(e) => setForm({ ...form, tin_number: e.target.value })} />
            </Field>
            <div className="sm:col-span-2">
              <Field label={t("address")}>
                <Input value={form.address} onChange={(e) => setForm({ ...form, address: e.target.value })} />
              </Field>
            </div>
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
