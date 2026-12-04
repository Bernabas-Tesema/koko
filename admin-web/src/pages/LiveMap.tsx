import { useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { CircleMarker, MapContainer, Polyline, TileLayer, Tooltip } from "react-leaflet";
import { api } from "../api/client";
import { Avatar, Badge, Card, ErrorState, PageHeader, Segmented, Spinner, StatusBadge, useAsync } from "../components/ui";
import { useI18n } from "../i18n";
import { money, timeAgo } from "../lib/format";

// Arba Minch city centre
const CENTER: [number, number] = [6.0333, 37.55];

interface Live {
  orders: any[];
  drivers: any[];
}

export default function LiveMap() {
  const { t, s, lang } = useI18n();
  const navigate = useNavigate();
  const [tab, setTab] = useState<"orders" | "drivers">("orders");
  const { data, error, loading, reload } = useAsync<Live>(() => api("/admin/live/"), [], 10000);

  const center = useMemo<[number, number]>(() => {
    const d = data?.drivers.find((x) => x.lat);
    const o = data?.orders.find((x) => x.restaurant_lat);
    if (o) return [Number(o.restaurant_lat), Number(o.restaurant_lng)];
    if (d) return [Number(d.lat), Number(d.lng)];
    return CENTER;
  }, [data]);

  if (error && !data) return <ErrorState message={error} onRetry={reload} />;

  return (
    <>
      <PageHeader title={t("liveMap")} subtitle={`${t("autoRefresh")} · 10s`} />
      <div className="grid gap-4 xl:grid-cols-[1fr_360px]">
        <Card pad={false} className="relative h-[70vh] overflow-hidden">
          {loading && !data ? (
            <Spinner />
          ) : (
            <MapContainer center={center} zoom={14} className="h-full w-full" scrollWheelZoom>
              <TileLayer attribution="&copy; OpenStreetMap" url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
              {data?.orders.map((o) => (
                <span key={o.id}>
                  {o.delivery_lat && o.restaurant_lat && (
                    <Polyline
                      positions={[
                        [Number(o.restaurant_lat), Number(o.restaurant_lng)],
                        [Number(o.delivery_lat), Number(o.delivery_lng)],
                      ]}
                      pathOptions={{ color: "#111113", weight: 2, dashArray: "4 6", opacity: 0.5 }}
                    />
                  )}
                  <CircleMarker
                    center={[Number(o.restaurant_lat), Number(o.restaurant_lng)]}
                    radius={8}
                    pathOptions={{ color: "#fff", weight: 2, fillColor: "#111113", fillOpacity: 1 }}
                    eventHandlers={{ click: () => navigate(`/orders?open=${o.id}`) }}
                  >
                    <Tooltip>
                      <b>{o.restaurant}</b> · #{o.order_number}
                      <br />
                      {s(o.status)}
                    </Tooltip>
                  </CircleMarker>
                  {o.delivery_lat && (
                    <CircleMarker
                      center={[Number(o.delivery_lat), Number(o.delivery_lng)]}
                      radius={6}
                      pathOptions={{ color: "#fff", weight: 2, fillColor: "#f47230", fillOpacity: 1 }}
                    >
                      <Tooltip>{o.customer}</Tooltip>
                    </CircleMarker>
                  )}
                </span>
              ))}
              {data?.drivers.map((d) => (
                <CircleMarker
                  key={d.id}
                  center={[Number(d.lat), Number(d.lng)]}
                  radius={9}
                  pathOptions={{ color: "#fff", weight: 3, fillColor: d.busy ? "#257de0" : "#06C167", fillOpacity: 1 }}
                >
                  <Tooltip>
                    <b>{d.name}</b> · {s(d.vehicle_type)}
                    <br />
                    {timeAgo(d.last_location_at, lang)}
                  </Tooltip>
                </CircleMarker>
              ))}
            </MapContainer>
          )}
          <div className="absolute bottom-4 left-4 z-[500] flex flex-wrap gap-3 rounded-2xl bg-white/95 px-4 py-2.5 text-xs font-medium shadow-pop">
            <Legend color="#111113" label={t("restaurant")} />
            <Legend color="#f47230" label={t("customer")} />
            <Legend color="#06C167" label={`${t("driver")} · ${s("online")}`} />
            <Legend color="#257de0" label={`${t("driver")} · ${t("active")}`} />
          </div>
        </Card>

        <Card pad={false} className="flex h-[70vh] flex-col">
          <div className="border-b border-line p-4">
            <Segmented
              value={tab}
              onChange={setTab}
              options={[
                { value: "orders", label: t("activeOrders"), count: data?.orders.length },
                { value: "drivers", label: t("onlineDrivers"), count: data?.drivers.length },
              ]}
            />
          </div>
          <div className="flex-1 divide-y divide-line overflow-y-auto">
            {tab === "orders"
              ? data?.orders.map((o) => (
                  <button key={o.id} onClick={() => navigate(`/orders?open=${o.id}`)} className="block w-full px-4 py-3 text-left hover:bg-canvas">
                    <div className="flex items-center justify-between">
                      <span className="text-sm font-bold">#{o.order_number}</span>
                      <span className="text-xs text-ink-3">{timeAgo(o.created_at, lang)}</span>
                    </div>
                    <p className="mt-0.5 truncate text-sm text-ink-2">
                      {o.restaurant} → {o.customer}
                    </p>
                    <div className="mt-1.5 flex items-center justify-between">
                      <StatusBadge status={o.status} />
                      <span className="text-xs font-semibold tabular-nums">{money(o.total, lang)}</span>
                    </div>
                  </button>
                ))
              : data?.drivers.map((d) => (
                  <div key={d.id} className="flex items-center gap-3 px-4 py-3">
                    <Avatar name={d.name} />
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-sm font-semibold">{d.name}</p>
                      <p className="text-xs text-ink-3">
                        {s(d.vehicle_type)} · {timeAgo(d.last_location_at, lang)}
                      </p>
                    </div>
                    {d.busy ? <Badge tone="blue">{t("active")}</Badge> : <Badge tone="green">{s("online")}</Badge>}
                  </div>
                ))}
            {data && (tab === "orders" ? data.orders : data.drivers).length === 0 && (
              <p className="py-16 text-center text-sm text-ink-3">{t("empty")}</p>
            )}
          </div>
        </Card>
      </div>
    </>
  );
}

function Legend({ color, label }: { color: string; label: string }) {
  return (
    <span className="flex items-center gap-1.5">
      <span className="h-2.5 w-2.5 rounded-full ring-2 ring-white" style={{ background: color, boxShadow: "0 0 0 1px #0002" }} /> {label}
    </span>
  );
}
