import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:latlong2/latlong.dart';

/// Shared OpenStreetMap live-track view for customer, restaurant, and driver.
class LiveTrackMap extends StatefulWidget {
  const LiveTrackMap({
    super.key,
    required this.restaurant,
    required this.customer,
    this.driver,
    this.routePoints,
    this.height,
    this.showLegend = true,
    this.interactive = true,
    this.pulseDriver = true,
    this.cameraPadding = const EdgeInsets.all(40),
  });

  final LatLng restaurant;
  final LatLng customer;
  final LatLng? driver;
  final List<LatLng>? routePoints;
  final double? height;
  final bool showLegend;
  final bool interactive;
  final bool pulseDriver;
  /// Keeps the whole route inside the visible map, clear of overlays.
  final EdgeInsets cameraPadding;

  static const LatLng arbaMinch = LatLng(6.0330, 37.5500);

  @override
  State<LiveTrackMap> createState() => _LiveTrackMapState();
}

class _LiveTrackMapState extends State<LiveTrackMap>
    with SingleTickerProviderStateMixin {
  static const Color _brand = Color(0xFF06C167);
  static const String _streetTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String _satelliteTiles =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  late final AnimationController _pulse;
  final _mapController = MapController();
  bool _satellite = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showFullRoute());
  }

  @override
  void didUpdateWidget(covariant LiveTrackMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.driver != oldWidget.driver ||
        widget.restaurant != oldWidget.restaurant ||
        widget.customer != oldWidget.customer ||
        widget.cameraPadding != oldWidget.cameraPadding) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showFullRoute());
    }
  }

  void _showFullRoute() {
    if (!mounted) return;
    final points = _route;
    if (points.isEmpty) return;
    try {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: widget.cameraPadding,
          maxZoom: 16.5,
          minZoom: 11,
        ),
      );
    } catch (_) {
      // Map is not laid out yet.
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _mapController.dispose();
    super.dispose();
  }

  LatLng get _center {
    final d = widget.driver;
    if (d != null) return d;
    return LatLng(
      (widget.restaurant.latitude + widget.customer.latitude) / 2,
      (widget.restaurant.longitude + widget.customer.longitude) / 2,
    );
  }

  List<LatLng> get _route {
    if (widget.routePoints != null && widget.routePoints!.length >= 2) {
      return widget.routePoints!;
    }
    final points = <LatLng>[widget.restaurant];
    if (widget.driver != null) points.add(widget.driver!);
    points.add(widget.customer);
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final map = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
        final h = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : (widget.height ?? 280);
        return SizedBox(
          width: w,
          height: widget.height ?? h,
          child: ClipRRect(
            borderRadius: widget.height == null
                ? BorderRadius.zero
                : BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 13,
                    initialCameraFit: CameraFit.coordinates(
                      coordinates: _route,
                      padding: widget.cameraPadding,
                      maxZoom: 16.5,
                      minZoom: 11,
                    ),
                    interactionOptions: InteractionOptions(
                      flags: widget.interactive
                          ? InteractiveFlag.all
                          : InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: _satellite ? _satelliteTiles : _streetTiles,
                      userAgentPackageName: 'com.kokodelivery.koko_delivery',
                    ),
                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution(
                          _satellite
                              ? tr('Esri, Maxar, Earthstar Geographics') : tr('OpenStreetMap contributors'),
                        ),
                      ],
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _route,
                          color: _brand.withValues(alpha: 0.85),
                          strokeWidth: 4.5,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: widget.restaurant,
                          width: 46,
                          height: 46,
                          child: const _Pin(
                            icon: Icons.storefront_rounded,
                            color: Color(0xFF222222),
                          ),
                        ),
                        Marker(
                          point: widget.customer,
                          width: 46,
                          height: 46,
                          child: const _Pin(
                            icon: Icons.home_rounded,
                            color: Color(0xFF22C55E),
                          ),
                        ),
                        if (widget.driver != null)
                          Marker(
                            point: widget.driver!,
                            width: 56,
                            height: 56,
                            child: widget.pulseDriver
                                ? AnimatedBuilder(
                                    animation: _pulse,
                                    builder: (context, child) {
                                      final t = _pulse.value;
                                      return Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                            width: 42 + t * 14,
                                            height: 42 + t * 14,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _brand.withValues(
                                                alpha: 0.22 - t * 0.12,
                                              ),
                                            ),
                                          ),
                                          child!,
                                        ],
                                      );
                                    },
                                    child: const _Pin(
                                      icon: Icons.delivery_dining_rounded,
                                      color: _brand,
                                      size: 52,
                                    ),
                                  )
                                : const _Pin(
                                    icon: Icons.delivery_dining_rounded,
                                    color: _brand,
                                    size: 52,
                                  ),
                          ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: widget.height == null ? MediaQuery.paddingOf(context).top + 58 : 12,
                  right: 12,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    elevation: 2,
                    shadowColor: const Color(0x33000000),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _satellite = !_satellite),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _satellite ? Icons.map_outlined : Icons.satellite_alt_rounded,
                              size: 16,
                              color: const Color(0xFF222222),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _satellite ? tr('Map') : tr('Satellite'),
                              style: AppText.style(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF222222),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.showLegend)
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _LegendDot(color: const Color(0xFF222222), label: tr('Store')),
                          const SizedBox(width: 10),
                          _LegendDot(color: _brand, label: tr('Driver')),
                          const SizedBox(width: 10),
                          _LegendDot(color: const Color(0xFF22C55E), label: tr('You')),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    return map;
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.icon,
    required this.color,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.42),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(tr(label),
          style: AppText.style(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF222222),
          ),
        ),
      ],
    );
  }
}

/// Interpolates a point along a straight path (mock live movement).
LatLng lerpLatLng(LatLng a, LatLng b, double t) {
  final clamped = t.clamp(0.0, 1.0);
  return LatLng(
    a.latitude + (b.latitude - a.latitude) * clamped,
    a.longitude + (b.longitude - a.longitude) * clamped,
  );
}

double haversineKm(LatLng a, LatLng b) {
  const r = 6371.0;
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final lat1 = _rad(a.latitude);
  final lat2 = _rad(b.latitude);
  final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return 2 * r * math.asin(math.sqrt(h));
}

double _rad(double deg) => deg * math.pi / 180;
