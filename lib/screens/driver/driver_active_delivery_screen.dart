import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/phone_launch.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/live_track_map.dart';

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
    final opened = await openPhoneCall(phone);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not open the phone app for this number'))),
      );
    }
  }

  Future<void> _sms(String phone) async {
    final opened = await openPhoneSms(phone);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Could not open messages for this number'))),
      );
    }
  }

  Future<void> _runAction(DriverProvider driver, DeliveryStatus next) async {
    String? pin;
    if (next == DeliveryStatus.delivered && driver.activeDelivery?.requiresPod == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(tr('Delivery PIN'), style: DriverUi.title()),
          content: TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            style: DriverUi.body(),
            decoration: InputDecoration(
              hintText: tr('Ask customer for PIN'),
              hintStyle: DriverUi.label(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'), style: DriverUi.body())),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: DriverUi.brand),
              child: Text(tr('Confirm'), style: DriverUi.button()),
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
          title: Text(tr('Failed delivery'), style: DriverUi.title()),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 3,
            style: DriverUi.body(),
            decoration: InputDecoration(
              hintText: tr('Customer unreachable, cancelled, etc.'),
              hintStyle: DriverUi.label(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'), style: DriverUi.body())),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: Text(tr('Report'), style: DriverUi.button()),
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
        SnackBar(content: Text(tr('Delivery completed · earnings updated'))),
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
        appBar: AppBar(title: Text(tr('Delivery'))),
        body: Center(child: Text(tr('No active delivery'))),
      );
    }

    final next = driver.nextSuggestedAction;
    final toRestaurant = job.status == DeliveryStatus.accepted ||
        job.status == DeliveryStatus.arrivedRestaurant ||
        job.status == DeliveryStatus.assigned;

    final mapInset = MediaQuery.sizeOf(context).height * 0.22;

    return Scaffold(
      backgroundColor: DriverUi.page,
      extendBody: true,
      bottomNavigationBar: _TripActions(
        next: next,
        toRestaurant: toRestaurant,
        cta: _ctaLabel(next),
        onPrimary: next == null ? null : () => _runAction(driver, next),
        onNavigate: () => _navigate(job, toRestaurant: toRestaurant),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: LiveTrackMap(
              restaurant: job.pickup,
              customer: job.dropoff,
              driver: driver.currentLocation,
              showLegend: false,
              interactive: true,
              cameraPadding: EdgeInsets.fromLTRB(40, 108, 40, mapInset),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    _MapButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4)),
                          ],
                        ),
                        child: Text(
                          'Order ${job.orderNumber}',
                          style: DriverUi.title(size: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.18,
            minChildSize: 0.13,
            maxChildSize: 0.88,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: DriverUi.page,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(color: Color(0x24000000), blurRadius: 18, offset: Offset(0, -4)),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E2E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
          if (job.isCash)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F8EF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: DriverUi.accent.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_rounded, color: DriverUi.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Collect cash on delivery'), style: DriverUi.label(size: 12)),
                        Text(
                          'ETB ${job.cashToCollect.toStringAsFixed(0)} from the customer',
                          style: DriverUi.title(size: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Prepaid · your fee is ETB ${job.feeEtb.toStringAsFixed(0)}. No cash to collect.',
                      style: DriverUi.body(size: 13).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          _WorkflowSteps(current: job.status),
          const SizedBox(height: 16),
          DriverUi.sectionTitle('Order details'),
          const SizedBox(height: 8),
          _card([
            _kv('Order', job.orderNumber),
            _kv('Restaurant', job.restaurantName),
            _kv('Your fee', 'ETB ${job.feeEtb.toStringAsFixed(0)}'),
            _kv(
              'Payment',
              job.isCash ? 'Cash · collect ETB ${job.cashToCollect.toStringAsFixed(0)}' : 'Prepaid',
            ),
            _kv('Distance', '${job.distanceKm.toStringAsFixed(1)} km · ~${job.etaMinutes} min'),
            if (job.items.isNotEmpty) ...[
              const Divider(height: 20),
              Text(tr('Items'), style: DriverUi.title(size: 14)),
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
                label: Text(tr('Call restaurant'), style: DriverUi.button(color: DriverUi.brand, size: 13)),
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
                    label: Text(tr('Call'), style: DriverUi.button(color: DriverUi.brand, size: 13)),
                  ),
                  TextButton.icon(
                    onPressed: () => _sms(job.customerPhone),
                    icon: const Icon(Icons.sms_outlined),
                    label: Text(tr('Message'), style: DriverUi.button(color: DriverUi.brand, size: 13)),
                  ),
                ],
              ),
            ] else
              Text(
                tr('Customer contact unlocks after pickup (privacy).'),
                style: DriverUi.label(),
              ),
          ]),
          if (driver.lastGpsUpdate != null) ...[
            const SizedBox(height: 12),
            Text(
              tr('Live location updating while this delivery is active'),
              style: DriverUi.label(size: 11),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _runAction(driver, DeliveryStatus.failed),
            child: Text(
              tr('Report failed / unreachable customer'),
              style: DriverUi.button(color: AppColors.error, size: 13),
            ),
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

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});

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
          child: Icon(icon, size: 18, color: DriverUi.ink),
        ),
      ),
    );
  }
}

class _TripActions extends StatelessWidget {
  const _TripActions({
    required this.next,
    required this.toRestaurant,
    required this.cta,
    required this.onPrimary,
    required this.onNavigate,
  });

  final DeliveryStatus? next;
  final bool toRestaurant;
  final String cta;
  final VoidCallback? onPrimary;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: onNavigate,
              style: OutlinedButton.styleFrom(
                foregroundColor: DriverUi.ink,
                side: const BorderSide(color: Color(0xFFE8E8E8)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: Icon(
                Icons.navigation_rounded,
                color: DriverUi.brand,
                semanticLabel: toRestaurant ? tr('Navigate to restaurant') : tr('Navigate to customer'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: onPrimary,
                style: FilledButton.styleFrom(
                  backgroundColor: DriverUi.brand,
                  disabledBackgroundColor: const Color(0xFFE8E8E8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  next == null ? 'Trip finished' : cta,
                  style: DriverUi.button(size: 14),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: DriverUi.cardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Step ${idx + 1} of ${_steps.length}', style: DriverUi.label(size: 11)),
              const Spacer(),
              Text(_steps[idx].label, style: DriverUi.title(color: DriverUi.brand, size: 13)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                Container(
                  width: i == idx ? 18 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: i <= idx ? DriverUi.brand : const Color(0xFFE8E8E8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                if (i != _steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i < idx ? DriverUi.brand : const Color(0xFFE8E8E8),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
