import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/live_track_map.dart';
import 'driver_active_delivery_screen.dart';
import 'driver_offer_detail_screen.dart';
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
          title: Text(tr('Location needed'), style: DriverUi.title()),
          content: Text(driver.locationMessage!, style: DriverUi.body()),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Not now'), style: DriverUi.body())),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await Geolocator.openAppSettings();
              },
              style: FilledButton.styleFrom(backgroundColor: DriverUi.brand),
              child: Text(tr('Open settings'), style: DriverUi.button()),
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
                        Text(tr('Good ${_greeting()},'), style: DriverUi.label(size: 13)),
                        const SizedBox(height: 2),
                        Text('$firstName 👋', style: DriverUi.display(size: 26)),
                        const SizedBox(height: 2),
                        Text(tr('KOKO Delivery Partner'), style: DriverUi.subtitle(color: DriverUi.brand, size: 13)),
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
              locationOk: driver.lastGpsUpdate != null,
              shiftLabel: _shiftLabel(driver.onlineSince),
              onChanged: (v) => _toggleOnline(driver, v),
            ),
            const SizedBox(height: 12),
            _GoalCard(
              earned: driver.todayEarnings,
              goal: DriverProvider.dailyGoalEtb,
              trips: driver.todayCompletedCount,
              tripGoal: DriverProvider.dailyTripGoal,
            ),
            const SizedBox(height: 12),
            _DemandBanner(text: driver.demandHint),
            const SizedBox(height: 12),
            _StatsStrip(
              active: driver.activeOrderCount,
              earned: driver.todayEarnings,
              completed: driver.todayCompletedCount,
              rating: driver.rating,
              acceptance: driver.acceptanceRate,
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
                  onDetails: () => context.pushFadeSlide(DriverOfferDetailScreen(jobId: o.id)),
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

  String _shiftLabel(DateTime? since) {
    if (since == null) return 'Start a shift to receive requests';
    final d = DateTime.now().difference(since);
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h <= 0) return 'On shift · ${m}m';
    return 'On shift · ${h}h ${m}m';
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
            border: Border.all(color: const Color(0xFFEEEEEE)),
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
    required this.shiftLabel,
    required this.onChanged,
  });

  final bool online;
  final bool locationOk;
  final String shiftLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final fg = online ? Colors.white : DriverUi.ink;
    final muted = online ? Colors.white.withValues(alpha: 0.78) : DriverUi.muted;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      decoration: BoxDecoration(
        gradient: online
            ? const LinearGradient(
                colors: [Color(0xFF000000), Color(0xFF262626)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: online ? null : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: (online ? const Color(0xFF262626) : Colors.black).withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: online ? AppColors.success : AppColors.error,
                  shape: BoxShape.circle,
                  boxShadow: online
                      ? [
                          BoxShadow(
                            color: AppColors.success.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                online ? tr('ONLINE') : tr('OFFLINE'),
                style: DriverUi.label(color: fg, size: 12).copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.6),
              ),
              const Spacer(),
              Switch.adaptive(
                value: online,
                activeThumbColor: Colors.white,
                activeTrackColor: DriverUi.brand,
                onChanged: onChanged,
              ),
            ],
          ),
          Text(
            online ? tr('Receiving nearby requests') : tr('Go online to receive requests'),
            style: DriverUi.title(color: fg, size: 18),
          ),
          const SizedBox(height: 4),
          Text(
            online
                ? (locationOk ? '$shiftLabel · GPS live' : '$shiftLabel · waiting for GPS')
                : 'You will not be offered new deliveries',
            style: DriverUi.body(color: muted, size: 13),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.earned,
    required this.goal,
    required this.trips,
    required this.tripGoal,
  });

  final double earned;
  final double goal;
  final int trips;
  final int tripGoal;

  @override
  Widget build(BuildContext context) {
    final moneyProgress = goal <= 0 ? 0.0 : (earned / goal).clamp(0.0, 1.0);
    final tripProgress = tripGoal <= 0 ? 0.0 : (trips / tripGoal).clamp(0.0, 1.0);
    final remaining = (goal - earned).clamp(0, goal);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.cardDecoration(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(tr("Today's goal"), style: DriverUi.title(size: 15)),
              const Spacer(),
              Text(
                'ETB ${earned.toStringAsFixed(0)} / ${goal.toStringAsFixed(0)}',
                style: DriverUi.money(size: 13),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: moneyProgress,
              minHeight: 8,
              backgroundColor: const Color(0xFFEEEEEE),
              color: DriverUi.brand,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            remaining <= 0
                ? 'Daily earnings goal reached'
                : 'ETB ${remaining.toStringAsFixed(0)} left · $trips of $tripGoal trips toward the peak bonus',
            style: DriverUi.label(size: 12),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: tripProgress,
              minHeight: 4,
              backgroundColor: const Color(0xFFEEEEEE),
              color: DriverUi.accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _DemandBanner extends StatelessWidget {
  const _DemandBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F8EF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DriverUi.accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_fire_department_rounded, color: DriverUi.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(tr(text), style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.active,
    required this.earned,
    required this.completed,
    required this.rating,
    required this.acceptance,
  });

  final int active;
  final double earned;
  final int completed;
  final double rating;
  final double acceptance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: DriverUi.cardDecoration(radius: 18),
      child: Row(
        children: [
          _cell('$active', 'Active'),
          _div(),
          _cell(earned.toStringAsFixed(0), 'ETB today'),
          _div(),
          _cell('$completed', 'Done'),
          _div(),
          _cell(rating.toStringAsFixed(1), 'Rating'),
          _div(),
          _cell('${(acceptance * 100).round()}%', 'Accept'),
        ],
      ),
    );
  }

  Widget _div() => Container(width: 1, height: 28, color: const Color(0xFFEEEEEE));

  Widget _cell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: DriverUi.title(size: 15)),
          const SizedBox(height: 2),
          Text(tr(label), style: DriverUi.label(size: 10), textAlign: TextAlign.center),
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
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.42,
            width: double.infinity,
            child: LiveTrackMap(
              height: MediaQuery.sizeOf(context).height * 0.42,
              restaurant: job.pickup,
              customer: job.dropoff,
              driver: driver.currentLocation,
              showLegend: false,
              interactive: false,
              cameraPadding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DriverUi.softChip(text: job.status.label, color: DriverUi.accent),
                    const SizedBox(width: 8),
                    DriverUi.softChip(
                      text: job.isCash ? 'Collect ETB ${job.cashToCollect.toStringAsFixed(0)}' : 'Prepaid',
                      color: job.isCash ? AppColors.star : AppColors.success,
                    ),
                    const Spacer(),
                    Text('~${job.etaMinutes} min', style: DriverUi.label()),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Order ${job.orderNumber}', style: DriverUi.title(size: 18)),
                Text(job.restaurantName, style: DriverUi.subtitle(size: 13)),
                const SizedBox(height: 12),
                _line(Icons.storefront_outlined, 'Pickup', job.pickupAddress),
                const SizedBox(height: 8),
                _line(Icons.location_on_outlined, 'Drop-off', job.dropoffAddress),
                const SizedBox(height: 8),
                _line(Icons.payments_outlined, 'Your fee', 'ETB ${job.feeEtb.toStringAsFixed(0)}'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onMap,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: DriverUi.ink,
                          side: const BorderSide(color: Color(0xFFE8E8E8)),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        label: Text(tr('Live map'), style: DriverUi.button(color: DriverUi.ink, size: 13)),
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
                        child: Text(tr('View details'), style: DriverUi.button(size: 13)),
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
              Text(tr(label), style: DriverUi.label(size: 11)),
              Text(value, style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.job,
    required this.onDetails,
    required this.onAccept,
    required this.onDecline,
  });

  final DeliveryJob job;
  final VoidCallback onDetails;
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
              Expanded(child: Text(job.orderNumber, style: DriverUi.title(size: 15))),
              Text('ETB ${job.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 16)),
            ],
          ),
          const SizedBox(height: 4),
          Text(tr('Your delivery fee'), style: DriverUi.label(size: 11)),
          const SizedBox(height: 12),
          _RouteLine(
            icon: Icons.storefront_outlined,
            title: job.restaurantName,
            subtitle: job.pickupAddress,
            showRail: true,
          ),
          _RouteLine(
            icon: Icons.location_on_outlined,
            title: job.dropoffArea,
            subtitle: job.dropoffAddress,
          ),
          if (job.items.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              job.items.map((item) => '${item.quantity}× ${item.name}').join(' · '),
              style: DriverUi.body(size: 13),
            ),
          ],
          if (job.pickupNotes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(job.pickupNotes, style: DriverUi.label(size: 12)),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DriverUi.softChip(
                text: '${job.distanceKm.toStringAsFixed(1)} km · ~${job.etaMinutes} min',
                color: DriverUi.ink,
              ),
              DriverUi.softChip(
                text: job.isCash ? 'Cash · collect ETB ${job.cashToCollect.toStringAsFixed(0)}' : 'Prepaid · no cash',
                color: job.isCash ? DriverUi.accent : AppColors.success,
              ),
              if (secs != null)
                DriverUi.softChip(
                  text: secs == 0 ? 'Expiring' : '${secs}s left',
                  color: secs <= 10 ? AppColors.error : DriverUi.brand,
                ),
            ],
          ),
          if (secs != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (secs / 60).clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: const Color(0xFFEEEEEE),
                color: secs <= 10 ? AppColors.error : DriverUi.brand,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: onDetails,
              style: OutlinedButton.styleFrom(
                foregroundColor: DriverUi.ink,
                side: const BorderSide(color: Color(0xFFE8E8E8)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(tr('View request details'), style: DriverUi.button(color: DriverUi.ink, size: 13)),
            ),
          ),
          const SizedBox(height: 8),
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
                  child: Text(tr('Reject'), style: DriverUi.button(color: AppColors.error, size: 14)),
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
                  child: Text(tr('Accept'), style: DriverUi.button(size: 14)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.showRail = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool showRail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Column(
            children: [
              Icon(icon, size: 16, color: DriverUi.brand),
              if (showRail)
                Container(
                  width: 2,
                  height: 28,
                  margin: const EdgeInsets.only(top: 2),
                  color: const Color(0xFFE8E8E8),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showRail ? 8 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(title), style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w700)),
                Text(tr(subtitle), style: DriverUi.label(size: 12)),
              ],
            ),
          ),
        ),
      ],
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
      child: Text(tr(text), style: DriverUi.body(color: DriverUi.muted)),
    );
  }
}
