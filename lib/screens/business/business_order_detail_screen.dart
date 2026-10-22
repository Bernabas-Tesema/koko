import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/business_provider.dart';
import '../../widgets/live_track_map.dart';

class BusinessOrderDetailScreen extends StatelessWidget {
  const BusinessOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  Future<void> _reject(BuildContext context, BusinessProvider biz) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject order?', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Rejection reason (required)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final err = biz.transitionOrder(
        orderId,
        BusinessOrderStatus.rejected,
        note: controller.text.trim(),
      );
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final business = context.watch<BusinessProvider>();
    final order = business.findOrder(orderId);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: const Center(child: Text('Order not found')),
      );
    }

    final actions = BusinessOrderTransitions.nextRestaurantActions(order.status);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          order.orderNumber,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _card([
            _row('Status', order.statusLabel),
            _row('Placed', DateFormat('MMM d · HH:mm').format(order.placedAt)),
            _row('Payment', '${order.paymentMethod} · ${order.paymentStatus}'),
          ]),
          const SizedBox(height: 12),
          Text('Customer', style: _h()),
          const SizedBox(height: 8),
          _card([
            _row('Name', order.customerName),
            _row('Phone', order.customerPhone),
            _row('Address', order.deliveryAddress),
            if (order.notes.isNotEmpty) _row('Notes', order.notes),
          ]),
          const SizedBox(height: 12),
          Text('Items', style: _h()),
          const SizedBox(height: 8),
          _card([
            for (final item in order.items) ...[
              _row(
                '${item.name} ×${item.quantity}',
                'ETB ${item.lineTotal.toStringAsFixed(0)}',
              ),
              if (item.customizations.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    item.customizations,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
            const Divider(),
            _row('Item subtotal', 'ETB ${order.subtotal.toStringAsFixed(0)}'),
            if (order.discount > 0)
              _row('Discounts', '- ETB ${order.discount.toStringAsFixed(0)}'),
            _row('Delivery fee', 'ETB ${order.deliveryFee.toStringAsFixed(0)}'),
            _row(
              'Restaurant revenue',
              'ETB ${order.restaurantRevenue.toStringAsFixed(0)}',
            ),
            _row('Customer total', 'ETB ${order.total.toStringAsFixed(0)}'),
          ]),
          const SizedBox(height: 12),
          Text('Delivery / driver', style: _h()),
          const SizedBox(height: 8),
          _card([
            _row('Driver', order.driverName ?? 'Not assigned yet'),
            _row('Driver status', order.driverStatus ?? '—'),
            if (order.driverNote != null) _row('Note', order.driverNote!),
          ]),
          const SizedBox(height: 12),
          Text('Map', style: _h()),
          const SizedBox(height: 8),
          LiveTrackMap(
            height: 200,
            restaurant: order.restaurantLatLng,
            customer: order.customerLatLng,
            driver: order.status == BusinessOrderStatus.pickedUp ||
                    order.status == BusinessOrderStatus.ready
                ? (order.driverLatLng ??
                    LatLng(
                      (order.restaurantLatLng.latitude + order.customerLatLng.latitude) / 2,
                      (order.restaurantLatLng.longitude + order.customerLatLng.longitude) / 2,
                    ))
                : null,
            showLegend: true,
            interactive: false,
          ),
          const SizedBox(height: 12),
          Text('Timeline', style: _h()),
          const SizedBox(height: 8),
          _card([
            for (final step in order.timeline)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, size: 16, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(step, style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                    ),
                  ],
                ),
              ),
          ]),
          if (order.rejectionReason != null) ...[
            const SizedBox(height: 12),
            _card([_row('Rejection reason', order.rejectionReason!)]),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Actions', style: _h()),
            const SizedBox(height: 8),
            if (actions.contains(BusinessOrderStatus.accepted))
              _actionBtn('Accept order', () => business.acceptOrder(order.id)),
            if (actions.contains(BusinessOrderStatus.rejected))
              _actionBtn('Reject order', () => _reject(context, business), danger: true),
            if (actions.contains(BusinessOrderStatus.preparing))
              _actionBtn('Start preparing', () => business.startPreparing(order.id)),
            if (actions.contains(BusinessOrderStatus.ready))
              _actionBtn('Mark ready for pickup', () => business.markReady(order.id)),
            if (order.status == BusinessOrderStatus.pickedUp ||
                order.status == BusinessOrderStatus.ready)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'After pickup, only the driver can complete delivery. Restaurant cannot mark delivered.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  TextStyle _h() => GoogleFonts.plusJakartaSans(
        fontWeight: FontWeight.w800,
        fontSize: 16,
        color: AppColors.textPrimary,
      );

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(String label, VoidCallback onTap, {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: danger ? AppColors.error : AppColors.primary,
          ),
          child: Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
