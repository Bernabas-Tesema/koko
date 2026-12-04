import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
  type ButtonHTMLAttributes,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from "react";
import { AlertTriangle, CheckCircle2, Inbox, Loader2, X } from "lucide-react";
import { useI18n } from "../i18n";
import { classNames, statusTone, type Tone } from "../lib/format";

/* ------------------------------------------------------------------ data hook */
export function useAsync<T>(fn: () => Promise<T>, deps: unknown[] = [], pollMs?: number) {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const fnRef = useRef(fn);
  fnRef.current = fn;
  const reload = useCallback(async (silent = false) => {
    if (!silent) setLoading(true);
    try {
      setData(await fnRef.current());
      setError(null);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setLoading(false);
    }
  }, []);
  useEffect(() => {
    reload();
    if (!pollMs) return;
    const id = setInterval(() => document.visibilityState === "visible" && reload(true), pollMs);
    return () => clearInterval(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  return { data, error, loading, reload, setData };
}

/* ------------------------------------------------------------------ primitives */
export function Card({ className, children, pad = true }: { className?: string; children: ReactNode; pad?: boolean }) {
  return (
    <div className={classNames("rounded-xl2 border border-line bg-white shadow-card", pad && "p-5", className)}>
      {children}
    </div>
  );
}

type Variant = "primary" | "dark" | "ghost" | "outline" | "danger" | "soft";
export function Button({
  variant = "outline",
  size = "md",
  loading,
  icon,
  className,
  children,
  ...rest
}: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; size?: "sm" | "md"; loading?: boolean; icon?: ReactNode }) {
  const styles: Record<Variant, string> = {
    primary: "bg-brand text-black hover:bg-brand-dark",
    dark: "bg-ink text-white hover:bg-black",
    ghost: "text-ink-2 hover:bg-canvas",
    outline: "border border-line bg-white text-ink hover:bg-canvas",
    danger: "bg-red-600 text-white hover:bg-red-700",
    soft: "bg-canvas text-ink hover:bg-line",
  };
  return (
    <button
      className={classNames(
        "inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-full font-semibold transition-colors",
        "focus:outline-none focus-visible:ring-2 focus-visible:ring-brand/60 disabled:cursor-not-allowed disabled:opacity-50",
        size === "sm" ? "h-8 px-3 text-[13px]" : "h-10 px-4 text-sm",
        styles[variant],
        className,
      )}
      disabled={loading || rest.disabled}
      {...rest}
    >
      {loading ? <Loader2 className="h-4 w-4 animate-spin" /> : icon}
      {children}
    </button>
  );
}

const toneClass: Record<Tone, string> = {
  green: "bg-emerald-50 text-emerald-700 ring-emerald-600/15",
  amber: "bg-amber-50 text-amber-800 ring-amber-600/20",
  red: "bg-red-50 text-red-700 ring-red-600/15",
  blue: "bg-blue-50 text-blue-700 ring-blue-600/15",
  violet: "bg-violet-50 text-violet-700 ring-violet-600/15",
  gray: "bg-zinc-100 text-zinc-700 ring-zinc-500/15",
};
const dotClass: Record<Tone, string> = {
  green: "bg-emerald-500",
  amber: "bg-amber-500",
  red: "bg-red-500",
  blue: "bg-blue-500",
  violet: "bg-violet-500",
  gray: "bg-zinc-400",
};

export function Badge({ tone = "gray", children, dot = true }: { tone?: Tone; children: ReactNode; dot?: boolean }) {
  return (
    <span className={classNames("inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-semibold ring-1 ring-inset", toneClass[tone])}>
      {dot && <span className={classNames("h-1.5 w-1.5 rounded-full", dotClass[tone])} />}
      {children}
    </span>
  );
}

export function StatusBadge({ status }: { status?: string | null }) {
  const { s } = useI18n();
  return <Badge tone={statusTone[status ?? ""] ?? "gray"}>{s(status)}</Badge>;
}

export function Field({ label, hint, children }: { label: string; hint?: string; children: ReactNode }) {
  return (
    <label className="block">
      <span className="mb-1.5 block text-[13px] font-semibold text-ink-2">{label}</span>
      {children}
      {hint && <span className="mt-1 block text-xs text-ink-3">{hint}</span>}
    </label>
  );
}

const inputCls =
  "w-full rounded-xl border border-line bg-white px-3.5 py-2.5 text-sm text-ink placeholder:text-ink-4 focus:border-ink focus:outline-none focus:ring-0";
export const Input = (p: InputHTMLAttributes<HTMLInputElement>) => <input {...p} className={classNames(inputCls, p.className)} />;
export const Textarea = (p: TextareaHTMLAttributes<HTMLTextAreaElement>) => (
  <textarea rows={3} {...p} className={classNames(inputCls, "resize-y", p.className)} />
);
export const Select = (p: SelectHTMLAttributes<HTMLSelectElement>) => (
  <select {...p} className={classNames(inputCls, "pr-8", p.className)} />
);

export function Toggle({ checked, onChange, label }: { checked: boolean; onChange: (v: boolean) => void; label?: string }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      onClick={() => onChange(!checked)}
      className={classNames("relative h-6 w-11 shrink-0 rounded-full transition-colors", checked ? "bg-brand" : "bg-zinc-300")}
    >
      <span className={classNames("absolute top-0.5 h-5 w-5 rounded-full bg-white shadow transition-all", checked ? "left-[22px]" : "left-0.5")} />
    </button>
  );
}

export function Segmented<T extends string>({
  value,
  onChange,
  options,
}: {
  value: T;
  onChange: (v: T) => void;
  options: { value: T; label: string; count?: number }[];
}) {
  return (
    <div className="inline-flex max-w-full overflow-x-auto rounded-full bg-canvas p-1">
      {options.map((o) => (
        <button
          key={o.value}
          onClick={() => onChange(o.value)}
          className={classNames(
            "flex items-center gap-1.5 whitespace-nowrap rounded-full px-3.5 py-1.5 text-[13px] font-semibold transition",
            value === o.value ? "bg-white text-ink shadow-card" : "text-ink-3 hover:text-ink",
          )}
        >
          {o.label}
          {o.count != null && o.count > 0 && (
            <span className={classNames("rounded-full px-1.5 text-[11px]", value === o.value ? "bg-ink text-white" : "bg-line text-ink-2")}>
              {o.count}
            </span>
          )}
        </button>
      ))}
    </div>
  );
}

export function PageHeader({ title, subtitle, actions }: { title: string; subtitle?: string; actions?: ReactNode }) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 className="text-[26px] font-extrabold tracking-tight text-ink">{title}</h1>
        {subtitle && <p className="mt-1 text-sm text-ink-3">{subtitle}</p>}
      </div>
      {actions && <div className="flex flex-wrap items-center gap-2">{actions}</div>}
    </div>
  );
}

export function Spinner({ label }: { label?: string }) {
  return (
    <div className="flex items-center justify-center gap-2 py-16 text-sm text-ink-3">
      <Loader2 className="h-5 w-5 animate-spin" /> {label}
    </div>
  );
}

export function EmptyState({ title, hint, icon }: { title?: string; hint?: string; icon?: ReactNode }) {
  const { t } = useI18n();
  return (
    <div className="flex flex-col items-center justify-center px-6 py-16 text-center">
      <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-2xl bg-canvas text-ink-3">{icon ?? <Inbox className="h-6 w-6" />}</div>
      <p className="font-semibold text-ink">{title ?? t("empty")}</p>
      <p className="mt-1 max-w-sm text-sm text-ink-3">{hint ?? t("emptyHint")}</p>
    </div>
  );
}

export function ErrorState({ message, onRetry }: { message: string; onRetry?: () => void }) {
  const { t } = useI18n();
  return (
    <div className="flex flex-col items-center justify-center px-6 py-16 text-center">
      <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-2xl bg-red-50 text-red-600">
        <AlertTriangle className="h-6 w-6" />
      </div>
      <p className="font-semibold text-ink">{t("error")}</p>
      <p className="mt-1 max-w-md text-sm text-ink-3">{message}</p>
      {onRetry && (
        <Button className="mt-4" onClick={onRetry}>
          {t("retry")}
        </Button>
      )}
    </div>
  );
}

/* ------------------------------------------------------------------ table */
export interface Column<T> {
  key: string;
  header: ReactNode;
  render: (row: T) => ReactNode;
  className?: string;
  align?: "right" | "left";
}

export function DataTable<T extends { id?: string }>({
  rows,
  columns,
  loading,
  error,
  onRetry,
  onRowClick,
  empty,
  rowKey,
}: {
  rows: T[] | null;
  columns: Column<T>[];
  loading?: boolean;
  error?: string | null;
  onRetry?: () => void;
  onRowClick?: (row: T) => void;
  empty?: ReactNode;
  rowKey?: (row: T, i: number) => string;
}) {
  const { t } = useI18n();
  if (error) return <ErrorState message={error} onRetry={onRetry} />;
  if (loading && !rows) return <Spinner label={t("loading")} />;
  if (!rows?.length) return <>{empty ?? <EmptyState />}</>;
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-left text-sm">
        <thead>
          <tr className="border-b border-line text-[12px] uppercase tracking-wide text-ink-3">
            {columns.map((c) => (
              <th key={c.key} className={classNames("whitespace-nowrap px-4 py-3 font-semibold first:pl-5 last:pr-5", c.align === "right" && "text-right", c.className)}>
                {c.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row, i) => (
            <tr
              key={rowKey ? rowKey(row, i) : row.id ?? i}
              onClick={onRowClick ? () => onRowClick(row) : undefined}
              className={classNames("border-b border-line/70 last:border-0", onRowClick && "cursor-pointer hover:bg-canvas/70")}
            >
              {columns.map((c) => (
                <td key={c.key} className={classNames("px-4 py-3 align-middle first:pl-5 last:pr-5", c.align === "right" && "text-right tabular-nums", c.className)}>
                  {c.render(row)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

/* ------------------------------------------------------------------ overlays */
export function Modal({
  open,
  onClose,
  title,
  children,
  footer,
  wide,
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  children: ReactNode;
  footer?: ReactNode;
  wide?: boolean;
}) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onClose]);
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/40 p-0 backdrop-blur-[2px] sm:items-center sm:p-6" onMouseDown={onClose}>
      <div
        role="dialog"
        aria-modal="true"
        onMouseDown={(e) => e.stopPropagation()}
        className={classNames("max-h-[92vh] w-full overflow-hidden rounded-t-3xl bg-white shadow-pop sm:rounded-3xl", wide ? "sm:max-w-2xl" : "sm:max-w-md")}
      >
        <div className="flex items-center justify-between border-b border-line px-6 py-4">
          <h2 className="text-lg font-bold">{title}</h2>
          <button onClick={onClose} className="rounded-full p-1.5 text-ink-3 hover:bg-canvas" aria-label="Close">
            <X className="h-5 w-5" />
          </button>
        </div>
        <div className="max-h-[65vh] overflow-y-auto px-6 py-5">{children}</div>
        {footer && <div className="flex justify-end gap-2 border-t border-line bg-canvas/50 px-6 py-4">{footer}</div>}
      </div>
    </div>
  );
}

export function Drawer({ open, onClose, title, children }: { open: boolean; onClose: () => void; title: ReactNode; children: ReactNode }) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onClose]);
  return (
    <div className={classNames("fixed inset-0 z-40", !open && "pointer-events-none")}>
      <div className={classNames("absolute inset-0 bg-black/30 transition-opacity", open ? "opacity-100" : "opacity-0")} onClick={onClose} />
      <aside
        className={classNames(
          "absolute right-0 top-0 flex h-full w-full max-w-xl flex-col bg-white shadow-pop transition-transform duration-300",
          open ? "translate-x-0" : "translate-x-full",
        )}
      >
        <div className="flex items-center justify-between border-b border-line px-6 py-4">
          <div className="min-w-0 text-lg font-bold">{title}</div>
          <button onClick={onClose} className="rounded-full p-1.5 text-ink-3 hover:bg-canvas" aria-label="Close">
            <X className="h-5 w-5" />
          </button>
        </div>
        <div className="flex-1 overflow-y-auto">{open && children}</div>
      </aside>
    </div>
  );
}

/** Small prompt dialog (reason for reject/suspend/cancel). */
export function usePrompt() {
  const { t } = useI18n();
  const [state, setState] = useState<{ title: string; label: string; resolve: (v: string | null) => void; danger?: boolean } | null>(null);
  const [value, setValue] = useState("");
  const ask = (title: string, label: string, danger = true) =>
    new Promise<string | null>((resolve) => {
      setValue("");
      setState({ title, label, resolve, danger });
    });
  const finish = (v: string | null) => {
    state?.resolve(v);
    setState(null);
  };
  const node = (
    <Modal
      open={!!state}
      onClose={() => finish(null)}
      title={state?.title ?? ""}
      footer={
        <>
          <Button onClick={() => finish(null)}>{t("cancel")}</Button>
          <Button variant={state?.danger ? "danger" : "dark"} onClick={() => finish(value)}>
            {t("confirm")}
          </Button>
        </>
      }
    >
      <Field label={state?.label ?? ""}>
        <Textarea autoFocus value={value} onChange={(e) => setValue(e.target.value)} />
      </Field>
    </Modal>
  );
  return { ask, node };
}

/* ------------------------------------------------------------------ toasts */
type Toast = { id: number; message: string; tone: "success" | "error" };
const ToastCtx = createContext<(message: string, tone?: Toast["tone"]) => void>(() => {});
export const useToast = () => useContext(ToastCtx);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const push = useCallback((message: string, tone: Toast["tone"] = "success") => {
    const id = Date.now() + Math.random();
    setToasts((t) => [...t, { id, message, tone }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 4200);
  }, []);
  return (
    <ToastCtx.Provider value={push}>
      {children}
      <div className="pointer-events-none fixed bottom-5 left-1/2 z-[60] flex -translate-x-1/2 flex-col items-center gap-2">
        {toasts.map((t) => (
          <div key={t.id} className="pointer-events-auto flex items-center gap-2.5 rounded-full bg-ink px-4 py-2.5 text-sm font-medium text-white shadow-pop">
            {t.tone === "success" ? <CheckCircle2 className="h-4 w-4 text-brand" /> : <AlertTriangle className="h-4 w-4 text-red-400" />}
            {t.message}
          </div>
        ))}
      </div>
    </ToastCtx.Provider>
  );
}

/** Wrap an async action with toast feedback. */
export function useAction() {
  const toast = useToast();
  const [busy, setBusy] = useState<string | null>(null);
  const run = async (key: string, fn: () => Promise<unknown>, success?: string) => {
    setBusy(key);
    try {
      await fn();
      if (success) toast(success);
      return true;
    } catch (e) {
      toast((e as Error).message, "error");
      return false;
    } finally {
      setBusy(null);
    }
  };
  return { busy, run };
}

export function Avatar({ name, size = 36 }: { name?: string | null; size?: number }) {
  const initials = (name || "?")
    .split(" ")
    .map((p) => p[0])
    .slice(0, 2)
    .join("")
    .toUpperCase();
  const hue = [...(name || "")].reduce((a, c) => a + c.charCodeAt(0), 0) % 360;
  return (
    <span
      className="inline-flex shrink-0 items-center justify-center rounded-full font-bold text-ink"
      style={{ width: size, height: size, fontSize: size * 0.38, background: `hsl(${hue} 70% 90%)` }}
    >
      {initials}
    </span>
  );
}

export function Stat({ label, value, sub, icon }: { label: string; value: ReactNode; sub?: ReactNode; icon?: ReactNode }) {
  return (
    <Card>
      <div className="flex items-start justify-between">
        <p className="text-[13px] font-semibold text-ink-3">{label}</p>
        {icon && <span className="text-ink-4">{icon}</span>}
      </div>
      <p className="mt-2 text-[28px] font-extrabold leading-none tracking-tight tabular-nums text-ink">{value}</p>
      {sub && <div className="mt-2 text-xs text-ink-3">{sub}</div>}
    </Card>
  );
}
