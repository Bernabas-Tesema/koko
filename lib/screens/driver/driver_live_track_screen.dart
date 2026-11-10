import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/utils/phone_launch.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/live_track_map.dart';

class DriverLiveTrackScreen extends StatelessWidget {
  const DriverLiveTrackScreen({super.key, this.jobId});

  final String? jobId;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final job = driver.activeDelivery;
    if (job == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live track')),
        body: const Center(child: Text('No active delivery')),
      );
    }

    final etaKm = haversineKm(driver.currentLocation, job.dropoff);
    final etaMin = (etaKm * 4).clamp(3, 45).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: LiveTrackMap(
              restaurant: job.pickup,
              customer: job.dropoff,
              driver: driver.currentLocation,
              showLegend: false,
              cameraPadding: EdgeInsets.fromLTRB(
                36,
                96,
                36,
                MediaQuery.sizeOf(context).height * 0.3,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  _RoundBtn(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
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
                        const Icon(Icons.timelapse_rounded, size: 18, color: _orange),
                        const SizedBox(width: 6),
                        Text(
                          'ETA $etaMin min',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.26,
            minChildSize: 0.18,
            maxChildSize: 0.58,
            builder: (context, scrollController) {
              return Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.zero,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0D6C8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          job.status.label,
                          style: GoogleFonts.plusJakartaSans(
                            color: _orange,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'ETB ${job.feeEtb.toStringAsFixed(0)}',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: _textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    job.restaurantName,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${job.pickupAddress} → ${job.dropoffAddress}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${job.customerName} · ${job.distanceKm.toStringAsFixed(1)} km · '
                    'GPS ${driver.lastGpsUpdate == null ? '—' : DateFormat('HH:mm:ss').format(driver.lastGpsUpdate!)}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final phone = job.canShowCustomerPhone
                                ? job.customerPhone
                                : job.restaurantPhone;
                            final opened = await openPhoneCall(phone);
                            if (!opened && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Could not open the phone app for this number'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.call_rounded),
                          label: Text(
                            job.canShowCustomerPhone ? 'Call' : 'Call store',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _textPrimary,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () => _advance(context, driver, job),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _orange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _actionLabel(job.status),
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
            },
          ),
        ],
      ),
    );
  }

  String _actionLabel(DeliveryStatus status) {
    final next = DriverStatusTransitions.nextActions(status);
    if (next.contains(DeliveryStatus.arrivedRestaurant)) return 'Arrived at restaurant';
    if (next.contains(DeliveryStatus.pickedUp)) return 'Confirm pickup';
    if (next.contains(DeliveryStatus.onTheWay)) return 'On the way';
    if (next.contains(DeliveryStatus.arrivedCustomer)) return 'Arrived at customer';
    if (next.contains(DeliveryStatus.delivered)) return 'Confirm delivery';
    return 'Continue';
  }

  void _advance(BuildContext context, DriverProvider driver, DeliveryJob job) {
    final next = driver.nextSuggestedAction;
    if (next == null) return;
    final err = driver.advanceStatus(next);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err, style: GoogleFonts.plusJakartaSans())),
      );
      return;
    }
    if (driver.activeDelivery == null) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delivery completed', style: GoogleFonts.plusJakartaSans()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: const Color(0x33000000),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 18, color: const Color(0xFF222222)),
        ),
      ),
    );
  }
}
