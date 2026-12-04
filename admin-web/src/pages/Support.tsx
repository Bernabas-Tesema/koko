import { useEffect, useState } from "react";
import { CheckCircle2, Send } from "lucide-react";
import { api } from "../api/client";
import { Avatar, Badge, Button, Card, EmptyState, ErrorState, PageHeader, Segmented, Spinner, StatusBadge, Textarea, useAction, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { classNames, dateTime, timeAgo } from "../lib/format";

export default function Support() {
  const { t, s, lang } = useI18n();
  const [status, setStatus] = useState<"open" | "in_progress" | "resolved" | "">("open");
  const { data, error, loading, reload } = useAsync<any[]>(() => api(`/admin/tickets/?status=${status}`), [status], 30000);
  const [selected, setSelected] = useState<string | null>(null);
  const [reply, setReply] = useState("");
  const { busy, run } = useAction();
  const ticket = data?.find((x) => x.id === selected) ?? null;
  useEffect(() => {
    if (!selected && data?.length) setSelected(data[0].id);
  }, [data, selected]);

  const update = async (body: Record<string, unknown>) => {
    if (!ticket) return;
    if (await run("u", () => api(`/admin/tickets/${ticket.id}/`, { method: "PATCH", body }), t("done"))) {
      setReply("");
      reload(true);
    }
  };

  return (
    <>
      <PageHeader title={t("support")} />
      <div className="mb-4">
        <Segmented value={status} onChange={(v) => { setStatus(v); setSelected(null); }} options={(["open", "in_progress", "resolved", ""] as const).map((v) => ({ value: v, label: v ? s(v) : t("all") }))} />
      </div>
      {error ? (
        <ErrorState message={error} onRetry={reload} />
      ) : loading && !data ? (
        <Spinner />
      ) : !data?.length ? (
        <Card><EmptyState /></Card>
      ) : (
        <div className="grid gap-4 lg:grid-cols-[360px_1fr]">
          <Card pad={false} className="max-h-[72vh] divide-y divide-line overflow-y-auto">
            {data.map((x) => (
              <button
                key={x.id}
                onClick={() => setSelected(x.id)}
                className={classNames("block w-full px-4 py-3.5 text-left", selected === x.id ? "bg-canvas" : "hover:bg-canvas/60")}
              >
                <div className="flex items-center justify-between gap-2">
                  <p className="truncate text-sm font-semibold">{x.subject}</p>
                  <span className="shrink-0 text-xs text-ink-3">{timeAgo(x.created_at, lang)}</span>
                </div>
                <p className="mt-0.5 truncate text-xs text-ink-3">
                  {x.user} · {s(x.role)}
                </p>
                <div className="mt-2 flex gap-1.5">
                  <StatusBadge status={x.status} />
                  {x.priority === "high" && <Badge tone="red">{s("high")}</Badge>}
                </div>
              </button>
            ))}
          </Card>
          {ticket && (
            <Card pad={false} className="flex max-h-[72vh] flex-col">
              <div className="flex flex-wrap items-start justify-between gap-3 border-b border-line p-5">
                <div>
                  <h2 className="text-lg font-bold">{ticket.subject}</h2>
                  <p className="text-sm text-ink-3">
                    {ticket.user} · {ticket.phone}
                    {ticket.order_number && ` · #${ticket.order_number}`}
                  </p>
                </div>
                {ticket.status !== "resolved" && (
                  <Button size="sm" icon={<CheckCircle2 className="h-4 w-4" />} loading={busy === "u"} onClick={() => update({ status: "resolved" })}>
                    {t("markResolved")}
                  </Button>
                )}
              </div>
              <div className="flex-1 space-y-4 overflow-y-auto p-5">
                <Bubble name={ticket.user} text={ticket.description} at={dateTime(ticket.created_at, lang)} />
                {ticket.messages.map((m: any) => (
                  <Bubble key={m.id} name={m.sender} text={m.message} at={dateTime(m.created_at, lang)} mine={m.is_staff} />
                ))}
              </div>
              <div className="flex gap-2 border-t border-line p-4">
                <Textarea rows={2} placeholder={t("replyPlaceholder")} value={reply} onChange={(e) => setReply(e.target.value)} />
                <Button
                  variant="dark"
                  className="self-end"
                  disabled={!reply.trim()}
                  loading={busy === "u"}
                  icon={<Send className="h-4 w-4" />}
                  onClick={() => update({ reply, status: ticket.status === "open" ? "in_progress" : ticket.status })}
                >
                  {t("reply")}
                </Button>
              </div>
            </Card>
          )}
        </div>
      )}
    </>
  );
}

function Bubble({ name, text, at, mine }: { name: string; text: string; at: string; mine?: boolean }) {
  return (
    <div className={classNames("flex gap-3", mine && "flex-row-reverse")}>
      <Avatar name={name} size={32} />
      <div className={classNames("max-w-[75%] rounded-2xl px-4 py-2.5", mine ? "bg-ink text-white" : "bg-canvas")}>
        <p className="whitespace-pre-wrap text-sm">{text}</p>
        <p className={classNames("mt-1 text-[11px]", mine ? "text-white/60" : "text-ink-3")}>
          {name} · {at}
        </p>
      </div>
    </div>
  );
}
