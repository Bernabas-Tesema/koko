import { useEffect, useState, type ReactNode } from "react";
import { Navigate, Route, Routes } from "react-router-dom";
import { session } from "./api/client";
import Layout from "./components/Layout";
import Login from "./pages/Login";
import Dashboard from "./pages/Dashboard";
import Orders from "./pages/Orders";
import LiveMap from "./pages/LiveMap";
import Restaurants from "./pages/Restaurants";
import Foods from "./pages/Foods";
import Partners from "./pages/Partners";
import Drivers from "./pages/Drivers";
import Users from "./pages/Users";
import Payments from "./pages/Payments";
import Payouts from "./pages/Payouts";
import DriverCash from "./pages/DriverCash";
import Marketing from "./pages/Marketing";
import Catalog from "./pages/Catalog";
import Zones from "./pages/Zones";
import Support from "./pages/Support";
import Reviews from "./pages/Reviews";
import Settings from "./pages/Settings";

function useSession() {
  const [s, setS] = useState(session.get());
  useEffect(() => {
    const on = () => setS(session.get());
    window.addEventListener("koko-session", on);
    window.addEventListener("storage", on);
    return () => {
      window.removeEventListener("koko-session", on);
      window.removeEventListener("storage", on);
    };
  }, []);
  return s;
}

function Protected({ children }: { children: ReactNode }) {
  const s = useSession();
  return s ? <>{children}</> : <Navigate to="/login" replace />;
}

export default function App() {
  const s = useSession();
  return (
    <Routes>
      <Route path="/login" element={s ? <Navigate to="/" replace /> : <Login />} />
      <Route
        element={
          <Protected>
            <Layout />
          </Protected>
        }
      >
        <Route index element={<Dashboard />} />
        <Route path="orders" element={<Orders />} />
        <Route path="live" element={<LiveMap />} />
        <Route path="restaurants" element={<Restaurants />} />
        <Route path="menu" element={<Foods />} />
        <Route path="partners" element={<Partners />} />
        <Route path="drivers" element={<Drivers />} />
        <Route path="users" element={<Users />} />
        <Route path="payments" element={<Payments />} />
        <Route path="payouts" element={<Payouts />} />
        <Route path="driver-cash" element={<DriverCash />} />
        <Route path="marketing" element={<Marketing />} />
        <Route path="catalog" element={<Catalog />} />
        <Route path="zones" element={<Zones />} />
        <Route path="support" element={<Support />} />
        <Route path="reviews" element={<Reviews />} />
        <Route path="settings" element={<Settings />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
