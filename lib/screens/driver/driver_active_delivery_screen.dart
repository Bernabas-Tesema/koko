import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/live_track_map.dart';
import 'driver_live_track_screen.dart';

class DriverActiveDeliveryScreen extends StatefulWidget {
  const DriverActiveDeliveryScreen({super.key, required this.jobId});

  final String jobId;

  @override
  State<DriverActiveDeliveryScreen> createState() => _DriverActiveDeliveryScreenState();
}

class _DriverActiveDeliveryScreenState extends State<DriverActiveDeliveryScreen> {
  final _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DriverProvider>().startLocationTracking();
    });
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _navigate(DeliveryJob job, {required bool toRestaurant}) async {
    final target = toRestaurant ? job.pickup : job.dropoff;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${target.latitude},${target.longitude}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _call(String phone) async {
    if (phone.isEmpty) return;
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _sms(String phone) async {
    if (phone.isEmpty) return;
    await launchUrl(Uri.parse('sms:$phone'));
  }

  Future<void> _runAction(DriverProvider driver, DeliveryStatus next) async {
    String? pin;
    if (next == DeliveryStatus.delivered && driver.activeDelivery?.requiresPod == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Delivery PIN', style: DriverUi.title()),
          content: TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            style: DriverUi.body(),
            decoration: InputDecoration(
              hintText: 'Ask customer for PIN',
              hintStyle: DriverUi.label(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: DriverUi.body())),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: DriverUi.brand),
              child: Text('Confirm', style: DriverUi.button()),
            ),
          ],
        ),
      );
      if (ok != true) return;
      pin = _pinCtrl.text.trim();
    }

    if (next == DeliveryStatus.failed) {
      final reasonCtrl = TextEditingController();
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Failed delivery', style: DriverUi.title()),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 3,
            style: DriverUi.body(),
            decoration: InputDecoration(
              hintText: 'Customer unreachable, cancelled, etc.',
              hintStyle: DriverUi.label(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: DriverUi.body())),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: Text('Report', style: DriverUi.button()),
            ),
          ],
        ),
      );
      if (ok != true) return;
      final err = driver.reportFailed(reasonCtrl.text.trim());
      reasonCtrl.dispose();
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      } else if (mounted) {
        Navigator.of(context).pop();
      }
      return;
    }

    final err = driver.advanceStatus(next, deliveryPin: pin);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (driver.activeDelivery == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery completed · earnings updated')),
      );
      Navigator.of(context).pop();
    }
  }

  String _ctaLabel(DeliveryStatus? next) {
    switch (next) {
      case DeliveryStatus.arrivedRestaurant:
        return 'Arrived at restaurant';
      case DeliveryStatus.pickedUp:
        return 'Confirm pickup';
      case DeliveryStatus.onTheWay:
        return 'On the way to customer';
      case DeliveryStatus.arrivedCustomer:
        return 'Arrived at customer';
      case DeliveryStatus.delivered:
        return 'Confirm delivery (PIN)';
      default:
        return 'Continue';
    }
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final job = driver.activeDelivery;
    if (job == null || job.id != widget.jobId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Delivery')),
        body: const Center(child: Text('No active delivery')),
      );
    }

    final next = driver.nextSuggestedAction;
    final toRestaurant = job.status == DeliveryStatus.accepted ||
        job.status == DeliveryStatus.arrivedRestaurant ||
        job.status == DeliveryStatus.assigned;

    return Scaffold(
      backgroundColor: DriverUi.page,
      appBar: AppBar(
        backgroundColor: DriverUi.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Order ${job.orderNumber}', style: DriverUi.title(size: 18)),
        actions: [
          IconButton(
            tooltip: 'Full map',
            onPressed: () => context.pushFadeSlide(DriverLiveTrackScreen(jobId: job.id)),
            icon: const Icon(Icons.fullscreen_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                LiveTrackMap(
                  height: 260,
                  restaurant: job.pickup,
                  customer: job.dropoff,
                  driver: driver.currentLocation,
                  showLegend: true,
                  interactive: true,
                ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: FilledButton.tonalIcon(
                    onPressed: () => context.pushFadeSlide(DriverLiveTrackScreen(jobId: job.id)),
                    icon: const Icon(Icons.navigation_rounded, size: 18),
                    label: const Text('Open tracking'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: DriverUi.cardDecoration(radius: 16),
            child: Row(
              children: [
                Text('Status', style: DriverUi.label()),
                const Spacer(),
                Text(job.status.label, style: DriverUi.title(color: DriverUi.brand, size: 14)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Order details'),
          const SizedBox(height: 8),
          _card([
            _kv('Order', job.orderNumber),
            _kv('Restaurant', job.restaurantName),
            _kv('Delivery fee', 'ETB ${job.feeEtb.toStringAsFixed(0)}'),
            _kv('Distance', '${job.distanceKm.toStringAsFixed(1)} km · ~${job.etaMinutes} min'),
            if (job.items.isNotEmpty) ...[
              const Divider(height: 20),
              Text('Items', style: DriverUi.title(size: 14)),
              for (final i in job.items)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• ${i.name} ×${i.quantity}', style: DriverUi.body(size: 13)),
                ),
            ],
          ]),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Pickup'),
          const SizedBox(height: 8),
          _card([
            Text(job.restaurantName, style: DriverUi.title(size: 15)),
            Text(job.pickupAddress, style: DriverUi.body(color: DriverUi.muted)),
            if (job.pickupNotes.isNotEmpty)
              Text('Note: ${job.pickupNotes}', style: DriverUi.body(size: 13).copyWith(fontStyle: FontStyle.italic)),
            if (job.restaurantPhone.isNotEmpty)
              TextButton.icon(
                onPressed: () => _call(job.restaurantPhone),
                icon: const Icon(Icons.call),
                label: Text('Call restaurant', style: DriverUi.button(color: DriverUi.brand, size: 13)),
              ),
          ]),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Customer'),
          const SizedBox(height: 8),
          _card([
            Text(job.customerDisplay, style: DriverUi.title(size: 15)),
            Text(job.dropoffAddress, style: DriverUi.body(color: DriverUi.muted)),
            if (job.notes.isNotEmpty)
              Text('Note: ${job.notes}', style: DriverUi.body(size: 13).copyWith(fontStyle: FontStyle.italic)),
            if (job.canShowCustomerPhone) ...[
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => _call(job.customerPhone),
                    icon: const Icon(Icons.call),
                    label: Text('Call', style: DriverUi.button(color: DriverUi.brand, size: 13)),
                  ),
                  TextButton.icon(
                    onPressed: () => _sms(job.customerPhone),
                    icon: const Icon(Icons.sms_outlined),
                    label: Text('Message', style: DriverUi.button(color: DriverUi.brand, size: 13)),
                  ),
                ],
              ),
            ] else
              Text(
                'Customer contact unlocks after pickup (privacy).',
                style: DriverUi.label(),
              ),
          ]),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Workflow'),
          const SizedBox(height: 8),
          _WorkflowSteps(current: job.status),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _navigate(job, toRestaurant: toRestaurant),
              icon: const Icon(Icons.navigation_rounded),
              style: OutlinedButton.styleFrom(
                foregroundColor: DriverUi.ink,
                side: const BorderSide(color: Color(0xFFE8E0D4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              label: Text(
                toRestaurant ? 'Navigate to restaurant' : 'Navigate to customer',
                style: DriverUi.button(color: DriverUi.ink, size: 13),
              ),
            ),
          ),
          if (driver.lastGpsUpdate != null) ...[
            const SizedBox(height: 8),
            Text(
              'Live location updating while this delivery is active',
              style: DriverUi.label(size: 11),
            ),
          ],
          const SizedBox(height: 16),
          if (next != null)
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: () => _runAction(driver, next),
                style: FilledButton.styleFrom(
                  backgroundColor: DriverUi.brand,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(_ctaLabel(next), style: DriverUi.button(size: 16)),
              ),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _runAction(driver, DeliveryStatus.failed),
            child: Text(
              'Report failed / unreachable customer',
              style: DriverUi.button(color: AppColors.error, size: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(k, style: DriverUi.label(size: 13))),
          Expanded(child: Text(v, style: DriverUi.title(size: 13))),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _WorkflowSteps extends StatelessWidget {
  const _WorkflowSteps({required this.current});

  final DeliveryStatus current;

  static const _steps = [
    DeliveryStatus.accepted,
    DeliveryStatus.arrivedRestaurant,
    DeliveryStatus.pickedUp,
    DeliveryStatus.onTheWay,
    DeliveryStatus.arrivedCustomer,
    DeliveryStatus.delivered,
  ];

  int get _index {
    final i = _steps.indexOf(current);
    if (i >= 0) return i;
    if (current == DeliveryStatus.assigned) return 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _index;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(
        children: [
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    i < idx
                        ? Icons.check_circle_rounded
                        : i == idx
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                    size: 18,
                    color: i <= idx ? DriverUi.brand : AppColors.border,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _steps[i].label,
                    style: i == idx
                        ? DriverUi.title(size: 13)
                        : DriverUi.body(
                            color: i <= idx ? DriverUi.ink : DriverUi.muted,
                            size: 13,
                          ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
