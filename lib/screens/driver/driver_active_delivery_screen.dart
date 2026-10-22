import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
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
    if (phone.isEmpty) return;
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _runAction(DriverProvider driver, DeliveryStatus next) async {
    String? pin;
    if (next == DeliveryStatus.delivered && driver.activeDelivery?.requiresPod == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Delivery PIN', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          content: TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Ask customer for PIN',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('Confirm'),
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
          title: Text('Failed delivery', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Customer unreachable, cancelled, etc.',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Report'),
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
        const SnackBar(content: Text('Delivery completed')),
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
        return 'Confirm delivery';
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          job.orderNumber,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Text('Status', style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary)),
                const Spacer(),
                Text(job.status.label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Pickup', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          _card([
            Text(job.restaurantName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
            Text(job.pickupAddress, style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary)),
            if (job.restaurantPhone.isNotEmpty)
              TextButton.icon(
                onPressed: () => _call(job.restaurantPhone),
                icon: const Icon(Icons.call),
                label: const Text('Call restaurant'),
              ),
            if (job.items.isNotEmpty) ...[
              const Divider(),
              Text('Items', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
              for (final i in job.items)
                Text('${i.name} ×${i.quantity}', style: GoogleFonts.plusJakartaSans(fontSize: 13)),
            ],
          ]),
          const SizedBox(height: 12),
          Text('Drop-off', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          _card([
            Text(job.customerDisplay, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
            Text(job.dropoffAddress, style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary)),
            if (job.notes.isNotEmpty)
              Text('Note: ${job.notes}', style: GoogleFonts.plusJakartaSans(fontStyle: FontStyle.italic)),
            if (job.canShowCustomerPhone)
              TextButton.icon(
                onPressed: () => _call(job.customerPhone),
                icon: const Icon(Icons.call),
                label: const Text('Call customer'),
              )
            else
              Text(
                'Customer contact unlocks after pickup.',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textSecondary),
              ),
          ]),
          const SizedBox(height: 12),
          Text('Map', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          LiveTrackMap(
            height: 220,
            restaurant: job.pickup,
            customer: job.dropoff,
            driver: driver.currentLocation,
            showLegend: true,
            interactive: true,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _navigate(job, toRestaurant: toRestaurant),
              icon: const Icon(Icons.navigation_rounded),
              label: Text(toRestaurant ? 'Navigate to restaurant' : 'Navigate to customer'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Compensation ETB ${job.feeEtb.toStringAsFixed(0)} · ${job.distanceKm.toStringAsFixed(1)} km',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          ),
          if (driver.lastGpsUpdate != null)
            Text(
              'Location updated · tracking while this delivery is active',
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textSecondary),
            ),
          const SizedBox(height: 16),
          if (next != null)
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: () => _runAction(driver, next),
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                child: Text(
                  _ctaLabel(next),
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _runAction(driver, DeliveryStatus.failed),
            child: Text(
              'Report failed / unreachable customer',
              style: GoogleFonts.plusJakartaSans(color: AppColors.error, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}
