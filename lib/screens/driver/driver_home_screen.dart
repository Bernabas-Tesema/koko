import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/live_track_map.dart';
import 'driver_active_delivery_screen.dart';
import 'driver_live_track_screen.dart';
import 'driver_notifications_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final d = context.read<DriverProvider>();
      if (d.activeDelivery != null) d.startLocationTracking();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _toggleOnline(DriverProvider driver, bool value) async {
    await driver.setOnline(value);
    if (!mounted) return;
    if (value && !driver.isOnline && driver.locationMessage != null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Location needed', style: DriverUi.title()),
          content: Text(driver.locationMessage!, style: DriverUi.body()),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Not now', style: DriverUi.body())),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await Geolocator.openAppSettings();
              },
              style: FilledButton.styleFrom(backgroundColor: DriverUi.brand),
              child: Text('Open settings', style: DriverUi.button()),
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
    final firstName = driver.driverName.split(' ').first;

    return Scaffold(
      backgroundColor: DriverUi.page,
      body: RefreshIndicator(
        color: DriverUi.brand,
        onRefresh: driver.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            SafeArea(
              bottom: false,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Good ${_greeting()},', style: DriverUi.label(size: 13)),
                        const SizedBox(height: 2),
                        Text('$firstName 👋', style: DriverUi.display(size: 26)),
                        const SizedBox(height: 2),
                        Text('KOKO Delivery Partner', style: DriverUi.subtitle(color: DriverUi.brand, size: 13)),
                      ],
                    ),
                  ),
                  _IconBubble(
                    icon: Icons.notifications_none_rounded,
                    badge: driver.unreadNotificationCount,
                    onTap: () => context.pushFadeSlide(const DriverNotificationsScreen()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _AvailabilityCard(
              online: driver.isOnline,
              locationOk: driver.lastGpsUpdate != null || driver.isOnline,
              onChanged: (v) => _toggleOnline(driver, v),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _MetricTile('${driver.activeOrderCount}', 'Active orders', Icons.local_shipping_outlined)),
                const SizedBox(width: 10),
                Expanded(child: _MetricTile('${driver.todayEarnings.toStringAsFixed(0)} ETB', "Today's earnings", Icons.payments_outlined)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _MetricTile('${driver.todayCompletedCount}', 'Completed today', Icons.check_circle_outline)),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    driver.rating.toStringAsFixed(1),
                    'Driver rating',
                    Icons.star_rounded,
                    iconColor: AppColors.star,
                  ),
                ),
              ],
            ),
            if (active != null) ...[
              const SizedBox(height: 22),
              DriverUi.sectionTitle('Current delivery'),
              const SizedBox(height: 12),
              _CurrentDeliveryCard(
                job: active,
                driver: driver,
                onDetails: () => context.pushFadeSlide(DriverActiveDeliveryScreen(jobId: active.id)),
                onMap: () => context.pushFadeSlide(DriverLiveTrackScreen(jobId: active.id)),
              ),
            ],
            const SizedBox(height: 22),
            DriverUi.sectionTitle(
              'New delivery requests',
              trailing: offers.isEmpty
                  ? null
                  : Text('${offers.length} nearby', style: DriverUi.label(color: DriverUi.accent, size: 12).copyWith(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            if (!driver.isOnline)
              const _Empty('Go online to receive suitable delivery requests near you.')
            else if (offers.isEmpty)
              const _Empty('No offers right now. Stay near busy areas in Arba Minch.')
            else
              ...offers.map(
                (o) => _OfferCard(
                  job: o,
                  onAccept: () async {
                    final err = await driver.claimOffer(o.id);
                    if (!context.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err, style: DriverUi.body(color: Colors.white))));
                    } else if (driver.activeDelivery != null) {
                      context.pushFadeSlide(DriverActiveDeliveryScreen(jobId: driver.activeDelivery!.id));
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

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

class _IconBubble extends StatelessWidget {
  const _IconBubble({required this.icon, required this.onTap, this.badge = 0});
  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFEDE6DA)),
          ),
          child: Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge', style: DriverUi.label(color: Colors.white, size: 10)),
            child: Icon(icon, color: DriverUi.ink),
          ),
        ),
      ),
    );
  }
}

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({
    required this.online,
    required this.locationOk,
    required this.onChanged,
  });

  final bool online;
  final bool locationOk;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: DriverUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your availability', style: DriverUi.label()),
          const SizedBox(height: 4),
          Text('Receive new delivery requests', style: DriverUi.title(size: 15)),
          const SizedBox(height: 14),
          Row(
            children: [
              DriverUi.softChip(
                text: online ? 'ONLINE' : 'OFFLINE',
                color: online ? AppColors.success : AppColors.error,
              ),
              const Spacer(),
              Switch.adaptive(
                value: online,
                activeThumbColor: DriverUi.brand,
                onChanged: onChanged,
              ),
            ],
          ),
          Text(
            online
                ? (locationOk ? 'Ready for deliveries · location available' : 'Online · waiting for GPS fix')
                : 'Offline · you will not receive new requests',
            style: DriverUi.label(size: 12),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile(this.value, this.label, this.icon, {this.iconColor});
  final String value;
  final String label;
  final IconData icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: (iconColor ?? DriverUi.brand).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor ?? DriverUi.brand),
          ),
          const SizedBox(height: 12),
          Text(value, style: DriverUi.title(size: 18)),
          const SizedBox(height: 2),
          Text(label, style: DriverUi.label(size: 11)),
        ],
      ),
    );
  }
}

class _CurrentDeliveryCard extends StatelessWidget {
  const _CurrentDeliveryCard({
    required this.job,
    required this.driver,
    required this.onDetails,
    required this.onMap,
  });

  final DeliveryJob job;
  final DriverProvider driver;
  final VoidCallback onDetails;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: DriverUi.cardDecoration(borderColor: DriverUi.accent.withValues(alpha: 0.28)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LiveTrackMap(
            height: 168,
            restaurant: job.pickup,
            customer: job.dropoff,
            driver: driver.currentLocation,
            showLegend: false,
            interactive: false,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DriverUi.softChip(text: 'In progress', color: DriverUi.accent),
                    const Spacer(),
                    Text(job.status.label, style: DriverUi.label()),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Order ${job.orderNumber}', style: DriverUi.title(size: 18)),
                Text('Restaurant: ${job.restaurantName}', style: DriverUi.subtitle(size: 13)),
                const SizedBox(height: 12),
                _line(Icons.storefront_outlined, 'Pickup location', job.pickupAddress),
                const SizedBox(height: 8),
                _line(Icons.location_on_outlined, 'Customer location', job.dropoffAddress),
                const SizedBox(height: 8),
                _line(Icons.payments_outlined, 'Delivery fee', '${job.feeEtb.toStringAsFixed(0)} ETB'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onMap,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: DriverUi.ink,
                          side: const BorderSide(color: Color(0xFFE8E0D4)),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        label: Text('Live map', style: DriverUi.button(color: DriverUi.ink, size: 13)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: onDetails,
                        style: FilledButton.styleFrom(
                          backgroundColor: DriverUi.brand,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('View details', style: DriverUi.button(size: 13)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: DriverUi.brand),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: DriverUi.label(size: 11)),
              Text(value, style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.job, required this.onAccept, required this.onDecline});

  final DeliveryJob job;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final secs = job.offerSecondsLeft;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(job.orderNumber, style: DriverUi.title(size: 15)),
              const Spacer(),
              if (secs != null) ...[
                DriverUi.softChip(
                  text: '${secs}s',
                  color: secs <= 10 ? AppColors.error : DriverUi.brand,
                ),
                const SizedBox(width: 8),
              ],
              Text('ETB ${job.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 16)),
            ],
          ),
          const SizedBox(height: 8),
          Text(job.restaurantName, style: DriverUi.subtitle(color: DriverUi.ink, size: 14)),
          const SizedBox(height: 4),
          Text('Pickup: ${job.pickupAddress}', style: DriverUi.label()),
          Text('Drop-off: ${job.dropoffArea} · ${job.dropoffAddress}', style: DriverUi.label()),
          const SizedBox(height: 6),
          Text(
            '${job.distanceKm.toStringAsFixed(1)} km · ~${job.etaMinutes} min',
            style: DriverUi.body(size: 12).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withValues(alpha: 0.35)),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Reject', style: DriverUi.button(color: AppColors.error, size: 14)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverUi.brand,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Accept', style: DriverUi.button(size: 14)),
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
      padding: const EdgeInsets.all(20),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Text(text, style: DriverUi.body(color: DriverUi.muted)),
    );
  }
}
