import { useEffect, useState } from "react";
import { NavLink, Outlet, useLocation, useNavigate } from "react-router-dom";
import {
  Banknote,
  Bike,
  ChefHat,
  ClipboardList,
  HandCoins,
  Headphones,
  LayoutDashboard,
  LogOut,
  Map as MapIcon,
  MapPinned,
  Megaphone,
  Menu,
  Search,
  Settings as SettingsIcon,
  Shapes,
  Star,
  Store,
  UtensilsCrossed,
  Users as UsersIcon,
  Wallet,
} from "lucide-react";
import { api, logout, session } from "../api/client";
import { useI18n, type TKey } from "../i18n";
import { classNames } from "../lib/format";
import { Avatar } from "./ui";

type Counts = Partial<Record<"pending_businesses" | "pending_drivers" | "pending_withdrawals" | "open_tickets" | "active_orders", number>>;

const NAV: { section: TKey; items: { to: string; label: TKey; icon: typeof LayoutDashboard; count?: keyof Counts }[] }[] = [
  {
    section: "overview",
    items: [
      { to: "/", label: "dashboard", icon: LayoutDashboard },
      { to: "/live", label: "liveMap", icon: MapIcon },
    ],
  },
  {
    section: "operations",
    items: [
      { to: "/orders", label: "orders", icon: ClipboardList, count: "active_orders" },
      { to: "/support", label: "support", icon: Headphones, count: "open_tickets" },
      { to: "/reviews", label: "reviews", icon: Star },
    ],
  },
  {
    section: "network",
    items: [
      { to: "/restaurants", label: "restaurants", icon: Store },
      { to: "/menu", label: "menu", icon: UtensilsCrossed },
      { to: "/partners", label: "partners", icon: ChefHat, count: "pending_businesses" },
      { to: "/drivers", label: "drivers", icon: Bike, count: "pending_drivers" },
      { to: "/users", label: "customers", icon: UsersIcon },
    ],
  },
  {
    section: "money",
    items: [
      { to: "/payments", label: "payments", icon: Banknote },
      { to: "/payouts", label: "payouts", icon: Wallet, count: "pending_withdrawals" },
      { to: "/driver-cash", label: "driverCash", icon: HandCoins },
    ],
  },
  {
    section: "growth",
    items: [
      { to: "/marketing", label: "promotions", icon: Megaphone },
      { to: "/catalog", label: "categories", icon: Shapes },
      { to: "/zones", label: "zones", icon: MapPinned },
    ],
  },
  { section: "system", items: [{ to: "/settings", label: "settings", icon: SettingsIcon }] },
];

export function LangSwitch({ dark }: { dark?: boolean }) {
  const { lang, setLang } = useI18n();
  return (
    <div className={classNames("inline-flex rounded-full p-0.5 text-xs font-bold", dark ? "bg-white/10" : "bg-canvas")}>
      {(["en", "am"] as const).map((l) => (
        <button
          key={l}
          onClick={() => {
            setLang(l);
            api("/auth/language/", { body: { language: l } }).catch(() => {});
          }}
          className={classNames(
            "rounded-full px-2.5 py-1 transition",
            lang === l ? (dark ? "bg-white text-ink" : "bg-white text-ink shadow-card") : dark ? "text-white/70" : "text-ink-3",
          )}
        >
          {l === "en" ? "EN" : "አማ"}
        </button>
      ))}
    </div>
  );
}

export default function Layout() {
  const { t } = useI18n();
  const [open, setOpen] = useState(false);
  const [counts, setCounts] = useState<Counts>({});
  const [q, setQ] = useState("");
  const location = useLocation();
  const navigate = useNavigate();
  const user = session.get()?.user;

  useEffect(() => setOpen(false), [location.pathname]);
  useEffect(() => {
    const load = () =>
      api<{ kpis: Counts }>("/admin/dashboard/?days=7")
        .then((d) => setCounts(d.kpis))
        .catch(() => {});
    load();
    const id = setInterval(load, 30000);
    return () => clearInterval(id);
  }, []);

  const sidebar = (
    <nav className="flex h-full flex-col bg-ink text-white">
      <div className="flex items-center gap-2.5 px-5 pb-4 pt-5">
        <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-brand text-lg font-black text-black">K</span>
        <div className="leading-tight">
          <p className="text-[15px] font-extrabold tracking-tight">KOKO</p>
          <p className="text-[11px] font-medium text-white/50">{t("appName")}</p>
        </div>
      </div>
      <div className="scrollbar-none flex-1 overflow-y-auto px-3 pb-4">
        {NAV.map((group) => (
          <div key={group.section} className="mt-4">
            <p className="px-3 pb-1.5 text-[11px] font-bold uppercase tracking-wider text-white/35">{t(group.section)}</p>
            {group.items.map((item) => {
              const n = item.count ? counts[item.count] : 0;
              return (
                <NavLink
                  key={item.to}
                  to={item.to}
                  end={item.to === "/"}
                  className={({ isActive }) =>
                    classNames(
                      "group flex items-center gap-3 rounded-xl px-3 py-2 text-[14px] font-medium transition",
                      isActive ? "bg-white text-ink" : "text-white/75 hover:bg-white/[.07] hover:text-white",
                    )
                  }
                >
                  <item.icon className="h-[18px] w-[18px]" strokeWidth={2} />
                  <span className="flex-1 truncate">{t(item.label)}</span>
                  {!!n && <span className="rounded-full bg-brand px-1.5 py-px text-[11px] font-bold text-black">{n}</span>}
                </NavLink>
              );
            })}
          </div>
        ))}
      </div>
      <div className="border-t border-white/10 p-3">
        <div className="flex items-center gap-3 rounded-xl px-2 py-2">
          <Avatar name={user?.full_name} size={34} />
          <div className="min-w-0 flex-1">
            <p className="truncate text-sm font-semibold">{user?.full_name}</p>
            <p className="truncate text-xs text-white/50">{user?.phone}</p>
          </div>
          <button onClick={logout} title={t("signOut")} className="rounded-lg p-2 text-white/60 hover:bg-white/10 hover:text-white">
            <LogOut className="h-4 w-4" />
          </button>
        </div>
      </div>
    </nav>
  );

  return (
    <div className="flex h-full">
      <aside className="hidden w-[248px] shrink-0 lg:block">{sidebar}</aside>
      {open && (
        <div className="fixed inset-0 z-40 lg:hidden">
          <div className="absolute inset-0 bg-black/40" onClick={() => setOpen(false)} />
          <aside className="absolute left-0 top-0 h-full w-[260px]">{sidebar}</aside>
        </div>
      )}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="sticky top-0 z-30 flex h-16 items-center gap-3 border-b border-line bg-white/85 px-4 backdrop-blur sm:px-6">
          <button className="rounded-lg p-2 hover:bg-canvas lg:hidden" onClick={() => setOpen(true)} aria-label="Menu">
            <Menu className="h-5 w-5" />
          </button>
          <form
            className="relative max-w-md flex-1"
            onSubmit={(e) => {
              e.preventDefault();
              if (q.trim()) navigate(`/orders?search=${encodeURIComponent(q.trim())}`);
            }}
          >
            <Search className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-ink-4" />
            <input
              value={q}
              onChange={(e) => setQ(e.target.value)}
              placeholder={t("searchPlaceholder")}
              className="h-10 w-full rounded-full bg-canvas pl-10 pr-4 text-sm placeholder:text-ink-4 focus:bg-white focus:outline-none focus:ring-2 focus:ring-ink"
            />
          </form>
          <div className="ml-auto flex items-center gap-2">
            <LangSwitch />
          </div>
        </header>
        <main className="flex-1 overflow-y-auto">
          <div className="mx-auto max-w-[1400px] px-4 py-6 sm:px-6 lg:px-8 lg:py-8">
            <Outlet />
          </div>
        </main>
      </div>
    </div>
  );
}
