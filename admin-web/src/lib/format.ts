export const money = (v: string | number | null | undefined, lang = "en") => {
  const n = Number(v ?? 0);
  const s = n.toLocaleString(lang === "am" ? "am-ET" : "en-US", { maximumFractionDigits: 2, minimumFractionDigits: n % 1 ? 2 : 0 });
  return lang === "am" ? `${s} ብር` : `ETB ${s}`;
};

export const compact = (v: number) =>
  Intl.NumberFormat("en", { notation: "compact", maximumFractionDigits: 1 }).format(v);

export const dateTime = (v?: string | null, lang = "en") =>
  v ? new Date(v).toLocaleString(lang === "am" ? "am-ET" : "en-GB", { dateStyle: "medium", timeStyle: "short" }) : "—";

export const timeAgo = (v?: string | null, lang = "en") => {
  if (!v) return "—";
  const rtf = new Intl.RelativeTimeFormat(lang === "am" ? "am" : "en", { numeric: "auto" });
  const diff = (new Date(v).getTime() - Date.now()) / 1000;
  const steps: [number, Intl.RelativeTimeFormatUnit][] = [
    [60, "second"], [3600, "minute"], [86400, "hour"], [604800, "day"], [2629800, "week"], [31557600, "month"],
  ];
  let unit: Intl.RelativeTimeFormatUnit = "year";
  let div = 31557600;
  for (let i = 0; i < steps.length; i++) {
    if (Math.abs(diff) < steps[i][0]) {
      unit = steps[i][1];
      div = i === 0 ? 1 : steps[i - 1][0];
      break;
    }
  }
  return rtf.format(Math.round(diff / div), unit);
};

export type Tone = "green" | "amber" | "red" | "blue" | "gray" | "violet";

export const statusTone: Record<string, Tone> = {
  awaiting_payment: "amber",
  pending: "amber",
  accepted: "blue",
  preparing: "blue",
  ready: "violet",
  driver_assigned: "violet",
  driver_accepted: "violet",
  arrived_at_restaurant: "violet",
  picked_up: "blue",
  on_the_way: "blue",
  arrived_at_customer: "blue",
  delivered: "green",
  cancelled: "red",
  rejected: "red",
  refunded: "gray",
  paid: "green",
  unpaid: "amber",
  pending_review: "amber",
  failed: "red",
  approved: "green",
  active: "green",
  online: "green",
  offline: "gray",
  suspended: "red",
  open: "amber",
  in_progress: "blue",
  resolved: "green",
  closed: "gray",
};

export const classNames = (...c: (string | false | null | undefined)[]) => c.filter(Boolean).join(" ");

/** Payment status "pending" reads as "Unpaid" (order "pending" reads as "New"). */
export const payStatus = (st?: string | null) => (st === "pending" ? "unpaid" : st);
export const reviewStatus = (st?: string | null) => (st === "pending" ? "pending_review" : st);
