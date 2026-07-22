import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
      backgroundColor: const Color(0xFFF8F8F8),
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
                            'Live map · Arba Minch',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              color: _textPrimary,
                            ),
                          ),
                          Text(
                            driver.isOnline
                                ? 'Sharing live GPS with customers & restaurants'
                                : 'Go online from Home to share GPS',
                            style: GoogleFonts.plusJakartaSans(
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
                      requestCount: driver.incomingRequests.length,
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

  static const Color _orange = Color(0xFFF59E0B);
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
                  'Active delivery',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: _textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    job.status.label,
                    style: GoogleFonts.plusJakartaSans(
                      color: _orange,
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
              style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onOpenTrack,
                icon: const Icon(Icons.navigation_rounded),
                label: Text(
                  'Open live track',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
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
            const Icon(Icons.local_shipping_outlined, color: Color(0xFFF59E0B)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isOnline
                    ? (requestCount > 0
                        ? '$requestCount nearby request${requestCount == 1 ? '' : 's'} on Home'
                        : 'No active job — waiting for requests')
                    : 'Go online to see live route on the map',
                style: GoogleFonts.plusJakartaSans(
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
