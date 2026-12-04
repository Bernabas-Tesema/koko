import { useState } from "react";
import { ArrowRight, Bike, ChefHat, ShieldCheck } from "lucide-react";
import { login } from "../api/client";
import { LangSwitch } from "../components/Layout";
import { Button, Field, Input } from "../components/ui";
import { useI18n } from "../i18n";

export default function Login() {
  const { t, lang } = useI18n();
  const [phone, setPhone] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    setError(null);
    try {
      await login(phone.trim(), password);
    } catch (err) {
      setError((err as Error).message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="grid min-h-full lg:grid-cols-[1.1fr_1fr]">
      <section className="relative hidden overflow-hidden bg-ink p-12 text-white lg:flex lg:flex-col">
        <div className="flex items-center gap-2.5">
          <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-brand text-xl font-black text-black">K</span>
          <span className="text-xl font-extrabold tracking-tight">KOKO</span>
        </div>
        <div className="mt-auto max-w-lg">
          <p className="mb-4 inline-flex items-center gap-2 rounded-full bg-white/10 px-3 py-1 text-xs font-semibold text-white/80">
            <span className="h-1.5 w-1.5 rounded-full bg-brand" /> Arba Minch · {lang === "am" ? "አርባ ምንጭ" : "Ethiopia"}
          </p>
          <h1 className="text-5xl font-extrabold leading-[1.05] tracking-tight">{t("tagline")}</h1>
          <div className="mt-10 grid grid-cols-3 gap-3">
            {[
              { icon: ChefHat, label: t("restaurants") },
              { icon: Bike, label: t("drivers") },
              { icon: ShieldCheck, label: t("payments") },
            ].map((f) => (
              <div key={f.label} className="rounded-2xl bg-white/[.06] p-4">
                <f.icon className="h-5 w-5 text-brand" />
                <p className="mt-3 text-sm font-semibold">{f.label}</p>
              </div>
            ))}
          </div>
        </div>
        <div className="pointer-events-none absolute -right-24 -top-24 h-96 w-96 rounded-full bg-brand/20 blur-3xl" />
      </section>

      <section className="flex flex-col bg-white px-6 py-8 sm:px-12">
        <div className="flex justify-end">
          <LangSwitch />
        </div>
        <div className="m-auto w-full max-w-sm">
          <div className="mb-8 lg:hidden">
            <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-brand text-xl font-black text-black">K</span>
          </div>
          <h2 className="text-3xl font-extrabold tracking-tight">{t("signIn")}</h2>
          <p className="mt-2 text-sm text-ink-3">{t("appName")}</p>
          <form onSubmit={submit} className="mt-8 space-y-4">
            <Field label={t("phone")}>
              <Input inputMode="tel" autoComplete="username" placeholder="09XX XXX XXX" value={phone} onChange={(e) => setPhone(e.target.value)} required />
            </Field>
            <Field label={t("password")}>
              <Input type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} required />
            </Field>
            {error && <p className="rounded-xl bg-red-50 px-3.5 py-2.5 text-sm font-medium text-red-700">{error}</p>}
            <Button type="submit" variant="dark" loading={loading} className="h-12 w-full text-[15px]">
              {loading ? t("signingIn") : t("signIn")} {!loading && <ArrowRight className="h-4 w-4" />}
            </Button>
          </form>
        </div>
      </section>
    </div>
  );
}
