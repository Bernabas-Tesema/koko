// Thin fetch wrapper around the Django API: JWT auth, silent refresh, typed errors.
const BASE = (import.meta.env.VITE_API_URL ?? "").replace(/\/$/, "") + "/api/v1";
const KEY = "koko_admin_session";

export interface Session {
  access: string;
  refresh: string;
  user: { id: string; full_name: string; phone: string; role: string; email?: string | null };
}

export class ApiError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.status = status;
  }
}

export const session = {
  get(): Session | null {
    try {
      return JSON.parse(localStorage.getItem(KEY) || "null");
    } catch {
      return null;
    }
  },
  set(s: Session | null) {
    if (s) localStorage.setItem(KEY, JSON.stringify(s));
    else localStorage.removeItem(KEY);
    window.dispatchEvent(new Event("koko-session"));
  },
};

function flattenErrors(errors: unknown): string {
  if (!errors) return "";
  if (typeof errors === "string") return errors;
  if (Array.isArray(errors)) return errors.map(flattenErrors).join(" ");
  if (typeof errors === "object") {
    const obj = errors as Record<string, unknown>;
    if (obj.detail) return flattenErrors(obj.detail);
    return Object.entries(obj)
      .map(([k, v]) => (k === "non_field_errors" ? flattenErrors(v) : `${k}: ${flattenErrors(v)}`))
      .join(" · ");
  }
  return String(errors);
}

let refreshing: Promise<boolean> | null = null;

async function refreshToken(): Promise<boolean> {
  const s = session.get();
  if (!s?.refresh) return false;
  refreshing ??= fetch(`${BASE}/auth/token/refresh/`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ refresh: s.refresh }),
  })
    .then(async (r) => {
      if (!r.ok) return false;
      const body = await r.json();
      session.set({ ...s, access: body.data.access, refresh: body.data.refresh ?? s.refresh });
      return true;
    })
    .catch(() => false)
    .finally(() => {
      refreshing = null;
    });
  return refreshing;
}

export async function api<T = any>(path: string, opts: { method?: string; body?: unknown; retry?: boolean } = {}): Promise<T> {
  const s = session.get();
  const isForm = opts.body instanceof FormData;
  const res = await fetch(`${BASE}${path}`, {
    method: opts.method ?? (opts.body ? "POST" : "GET"),
    headers: {
      ...(isForm ? {} : { "Content-Type": "application/json" }),
      ...(s?.access ? { Authorization: `Bearer ${s.access}` } : {}),
      "Accept-Language": localStorage.getItem("koko_lang") ?? "en",
    },
    body: opts.body ? (isForm ? (opts.body as FormData) : JSON.stringify(opts.body)) : undefined,
  });
  if (res.status === 401 && opts.retry !== false && s?.refresh) {
    if (await refreshToken()) return api<T>(path, { ...opts, retry: false });
    session.set(null);
  }
  let body: any = null;
  try {
    body = await res.json();
  } catch {
    /* empty body */
  }
  if (!res.ok || body?.success === false) {
    throw new ApiError(flattenErrors(body?.errors ?? body?.data ?? body) || res.statusText, res.status);
  }
  const data = body?.data ?? body;
  // Paginated responses → just the rows.
  if (data && typeof data === "object" && "results" in data && Array.isArray(data.results)) return data.results as T;
  return data as T;
}

export async function login(phone: string, password: string): Promise<Session> {
  const data = await api<Session>("/auth/login/", { body: { phone, password }, retry: false });
  if (data.user.role !== "admin" && data.user.role !== "super_admin") {
    throw new ApiError("This account is not an administrator.", 403);
  }
  session.set(data);
  return data;
}

export function logout() {
  const s = session.get();
  if (s) api("/auth/logout/", { body: { refresh: s.refresh }, retry: false }).catch(() => {});
  session.set(null);
}
