import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/phone_launch.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/live_track_map.dart';
import 'driver_active_delivery_screen.dart';

/// Full view of a new delivery request before the driver accepts it.
class DriverOfferDetailScreen extends StatefulWidget {
  const DriverOfferDetailScreen({super.key, required this.jobId});

  final String jobId;

  @override
  State<DriverOfferDetailScreen> createState() => _DriverOfferDetailScreenState();
}

class _DriverOfferDetailScreenState extends State<DriverOfferDetailScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _callRestaurant(String phone) async {
    final opened = await openPhoneCall(phone);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not open the phone app for this number'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final matches = driver.availableOffers.where((o) => o.id == widget.jobId);
    if (matches.isEmpty) {
      return Scaffold(
        backgroundColor: DriverUi.page,
        appBar: AppBar(
          backgroundColor: DriverUi.page,
          elevation: 0,
          title: Text(tr('Request'), style: DriverUi.title(size: 18)),
        ),
        body: Center(
          child: Text(tr('This request is no longer available.'), style: DriverUi.body(color: DriverUi.muted)),
        ),
      );
    }

    final job = matches.first;
    final secs = job.offerSecondsLeft;

    return Scaffold(
      backgroundColor: DriverUi.page,
      appBar: AppBar(
        backgroundColor: DriverUi.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(job.orderNumber, style: DriverUi.title(size: 18)),
        actions: [
          if (secs != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: DriverUi.softChip(
                  text: secs == 0 ? 'Expiring' : '${secs}s left',
                  color: secs <= 10 ? AppColors.error : DriverUi.brand,
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    driver.declineOffer(job.id);
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: BorderSide(color: AppColors.error.withValues(alpha: 0.35)),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(tr('Reject'), style: DriverUi.button(color: AppColors.error, size: 15)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    final err = await driver.claimOffer(job.id);
                    if (!context.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err, style: DriverUi.body(color: Colors.white))),
                      );
                      return;
                    }
                    final activeId = driver.activeDelivery?.id;
                    if (activeId == null) return;
                    context.pushReplacementFadeSlide(DriverActiveDeliveryScreen(jobId: activeId));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverUi.brand,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(tr('Accept'), style: DriverUi.button(size: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: LiveTrackMap(
              height: 220,
              restaurant: job.pickup,
              customer: job.dropoff,
              showLegend: false,
              interactive: true,
              pulseDriver: false,
              cameraPadding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: DriverUi.cardDecoration(radius: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Your fee'), style: DriverUi.label()),
                Text('ETB ${job.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 28)),
                const SizedBox(height: 8),
                Text(
                  '${job.distanceKm.toStringAsFixed(1)} km · about ${job.etaMinutes} min',
                  style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                DriverUi.softChip(
                  text: job.isCash
                      ? 'Cash · collect ETB ${job.cashToCollect.toStringAsFixed(0)}'
                      : 'Prepaid · no cash to collect',
                  color: job.isCash ? DriverUi.accent : AppColors.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Order'),
          const SizedBox(height: 8),
          _block([
            Text(job.restaurantName, style: DriverUi.title(size: 16)),
            const SizedBox(height: 8),
            if (job.items.isEmpty)
              Text(tr('Items will show when the restaurant confirms.'), style: DriverUi.body(color: DriverUi.muted))
            else
              for (final item in job.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        alignment: Alignment.center,
                        child: Text('${item.quantity}×', style: DriverUi.title(size: 13)),
                      ),
                      Expanded(child: Text(item.name, style: DriverUi.body(size: 14))),
                    ],
                  ),
                ),
          ]),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Pickup'),
          const SizedBox(height: 8),
          _block([
            Text(job.pickupAddress, style: DriverUi.body(size: 14).copyWith(fontWeight: FontWeight.w700)),
            if (job.pickupNotes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(job.pickupNotes, style: DriverUi.body(color: DriverUi.muted, size: 13)),
            ],
            if (job.restaurantPhone.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _callRestaurant(job.restaurantPhone),
                  icon: const Icon(Icons.call_rounded),
                  label: Text(tr('Call restaurant'), style: DriverUi.button(color: DriverUi.brand, size: 13)),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Drop-off'),
          const SizedBox(height: 8),
          _block([
            Text(job.customerDisplay, style: DriverUi.title(size: 15)),
            const SizedBox(height: 4),
            Text(job.dropoffAddress, style: DriverUi.body(color: DriverUi.muted)),
            if (job.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(job.notes, style: DriverUi.body(size: 13)),
            ],
            const SizedBox(height: 8),
            Text(
              tr('Customer phone unlocks after you pick up the order.'),
              style: DriverUi.label(size: 12),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _block(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}
