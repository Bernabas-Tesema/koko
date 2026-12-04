import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/live_track_map.dart';
import 'driver_live_track_screen.dart';

/// Driver map dashboard — live GPS + active job overlay.
class DriverMapScreen extends StatelessWidget {
  const DriverMapScreen({super.key});

  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final active = driver.activeDelivery;
    final restaurant = active?.pickup ?? const LatLng(6.0267, 37.5565);
    final customer = active?.dropoff ?? const LatLng(6.0368, 37.5482);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: LiveTrackMap(
              restaurant: restaurant,
              customer: customer,
              driver: driver.isOnline || active != null ? driver.currentLocation : null,
              showLegend: true,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      driver.isOnline ? Icons.gps_fixed_rounded : Icons.gps_off_rounded,
                      color: driver.isOnline ? const Color(0xFF22C55E) : _textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Live map · Arba Minch'),
                            style: AppText.style(
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                            ),
                          ),
                          Text(
                            driver.isOnline
                                ? tr('Sharing live GPS with customers & restaurants') : tr('Go online from Home to share GPS'),
                            style: AppText.style(
                              fontSize: 11,
                              color: _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                100 + MediaQuery.paddingOf(context).bottom,
              ),
              child: active != null
                  ? _ActiveCard(
                      job: active,
                      onOpenTrack: () => context.pushFadeSlide(
                        const DriverLiveTrackScreen(),
                      ),
                    )
                  : _IdleCard(
                      requestCount: driver.availableOffers.length,
                      isOnline: driver.isOnline,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.job, required this.onOpenTrack});

  final DeliveryJob job;
  final VoidCallback onOpenTrack;

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 8,
      shadowColor: const Color(0x33000000),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  tr('Active delivery'),
                  style: AppText.style(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: _textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _brand.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    job.status.label,
                    style: AppText.style(
                      color: _brand,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${job.restaurantName} → ${job.dropoffArea}',
              style: AppText.style(color: _textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onOpenTrack,
                icon: const Icon(Icons.navigation_rounded),
                label: Text(
                  tr('Open live track'),
                  style: AppText.style(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdleCard extends StatelessWidget {
  const _IdleCard({required this.requestCount, required this.isOnline});

  final int requestCount;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 8,
      shadowColor: const Color(0x33000000),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.local_shipping_outlined, color: Color(0xFF06C167)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isOnline
                    ? (requestCount > 0
                        ? '$requestCount nearby request${requestCount == 1 ? '' : 's'} on Home'
                        : 'No active job — waiting for requests')
                    : 'Go online to see live route on the map',
                style: AppText.style(
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF222222),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
