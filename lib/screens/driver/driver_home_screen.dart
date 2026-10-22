import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import 'driver_active_delivery_screen.dart';
import 'driver_notifications_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  Future<void> _toggleOnline(DriverProvider driver, bool value) async {
    await driver.setOnline(value);
    if (!mounted) return;
    if (value && !driver.isOnline && driver.locationMessage != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Location needed', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          content: Text(driver.locationMessage!, style: GoogleFonts.plusJakartaSans()),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Not now')),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await Geolocator.openAppSettings();
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final offers = driver.availableOffers;
    final active = driver.activeDelivery;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: driver.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            SafeArea(
              bottom: false,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    child: Text(
                      driver.driverName.isNotEmpty ? driver.driverName[0].toUpperCase() : 'D',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          driver.driverName,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          driver.isOnline ? 'Online · receiving offers' : 'Offline',
                          style: GoogleFonts.plusJakartaSans(
                            color: driver.isOnline ? AppColors.success : AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => context.pushFadeSlide(const DriverNotificationsScreen()),
                    icon: Badge(
                      isLabelVisible: driver.unreadNotificationCount > 0,
                      label: Text('${driver.unreadNotificationCount}'),
                      child: const Icon(Icons.notifications_none_rounded),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    driver.isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                    color: driver.isOnline ? AppColors.success : AppColors.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      driver.isOnline ? 'You are online' : 'Offline — no new delivery offers',
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Switch.adaptive(
                    value: driver.isOnline,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => _toggleOnline(driver, v),
                  ),
                ],
              ),
            ),
            if (!driver.isOnline) ...[
              const SizedBox(height: 8),
              Text(
                'Go online to receive nearby delivery requests. Location is requested only when you go online or track an active delivery.',
                style: GoogleFonts.plusJakartaSans(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: 'Completed today',
                    value: '${driver.todayCompletedCount}',
                    icon: Icons.check_circle_outline,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(
                    label: "Today's earnings",
                    value: 'ETB ${driver.todayEarnings.toStringAsFixed(0)}',
                    icon: Icons.payments_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: 'Pending offers',
                    value: '${offers.length}',
                    icon: Icons.inbox_outlined,
                    highlight: offers.isNotEmpty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Stat(
                    label: 'This week',
                    value: 'ETB ${driver.weekEarnings.toStringAsFixed(0)}',
                    icon: Icons.calendar_view_week_rounded,
                  ),
                ),
              ],
            ),
            if (active != null) ...[
              const SizedBox(height: 18),
              Text('Active delivery', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17)),
              const SizedBox(height: 8),
              _ActiveCard(
                job: active,
                onOpen: () => context.pushFadeSlide(DriverActiveDeliveryScreen(jobId: active.id)),
              ),
            ],
            const SizedBox(height: 18),
            Text('Available deliveries', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 8),
            if (!driver.isOnline)
              _Empty('Go online to see delivery offers near you.')
            else if (offers.isEmpty)
              _Empty('No offers right now. Stay near busy areas in Arba Minch.')
            else
              ...offers.map(
                (o) => _OfferCard(
                  job: o,
                  onAccept: () async {
                    final err = await driver.claimOffer(o.id);
                    if (!context.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                    } else if (driver.activeDelivery != null) {
                      context.pushFadeSlide(
                        DriverActiveDeliveryScreen(jobId: driver.activeDelivery!.id),
                      );
                    }
                  },
                  onDecline: () => driver.declineOffer(o.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: highlight ? Border.all(color: AppColors.accent, width: 1.4) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: highlight ? AppColors.accent : AppColors.primary),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 15)),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.job, required this.onOpen});
  final DeliveryJob job;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(job.orderNumber, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text(job.status.label, style: GoogleFonts.plusJakartaSans(color: AppColors.accent, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              Text(job.restaurantName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
              Text(
                'Next: continue delivery',
                style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.job,
    required this.onAccept,
    required this.onDecline,
  });

  final DeliveryJob job;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(job.orderNumber, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(
                'ETB ${job.feeEtb.toStringAsFixed(0)}',
                style: GoogleFonts.plusJakartaSans(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(job.restaurantName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          Text('Pickup: ${job.pickupAddress}', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textSecondary)),
          Text(
            'Drop-off area: ${job.dropoffArea}',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            '${job.distanceKm.toStringAsFixed(1)} km · ~${job.etaMinutes} min',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          if (job.pickupNotes.isNotEmpty)
            Text('Note: ${job.pickupNotes}', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontStyle: FontStyle.italic)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Text(text, style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary)),
    );
  }
}
