import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../providers/business_provider.dart';
import '../../widgets/live_track_map.dart';

class BusinessOrderDetailScreen extends StatelessWidget {
  const BusinessOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final business = context.watch<BusinessProvider>();
    BusinessOrder? order;
    for (final o in business.orders) {
      if (o.id == orderId) order = o;
    }

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order')),
        body: const Center(child: Text('Order not found')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: Text(
          order.orderNumber,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: _textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _card(
            children: [
              _row('Status', order.statusLabel),
              _row('Customer', order.customerName),
              _row('Phone', order.customerPhone),
              _row('Address', order.deliveryAddress),
              _row('Items', order.itemsSummary),
              _row('Total', 'ETB ${order.total.toStringAsFixed(0)}'),
              _row('Placed', DateFormat('MMM d · HH:mm').format(order.placedAt)),
              if (order.driverName != null) _row('Driver', order.driverName!),
              if (order.driverNote != null) _row('Tracking', order.driverNote!),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Live map',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          LiveTrackMap(
            height: 220,
            restaurant: order.restaurantLatLng,
            customer: order.customerLatLng,
            driver: order.status == BusinessOrderStatus.outForDelivery ||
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
          const SizedBox(height: 14),
          Text(
            'Live tracking',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _card(
            children: [
              for (var i = 0; i < order.timeline.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: i == order.timeline.length - 1 ? _orange : const Color(0xFF22C55E),
                              shape: BoxShape.circle,
                            ),
                          ),
                          if (i != order.timeline.length - 1)
                            Container(width: 2, height: 28, color: const Color(0xFFE8E8E8)),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          order.timeline[i],
                          style: GoogleFonts.plusJakartaSans(
                            color: _textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          ..._actions(context, order),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context, BusinessOrder order) {
    final biz = context.read<BusinessProvider>();
    final buttons = <Widget>[];

    void addBtn(String label, VoidCallback onTap, {bool primary = true}) {
      buttons.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: primary
                ? ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                  )
                : OutlinedButton(
                    onPressed: onTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                  ),
          ),
        ),
      );
    }

    switch (order.status) {
      case BusinessOrderStatus.neu:
        addBtn('Accept order', () => biz.acceptOrder(order.id));
        addBtn('Reject order', () => biz.rejectOrder(order.id), primary: false);
      case BusinessOrderStatus.preparing:
        addBtn('Mark ready for pickup', () => biz.markReady(order.id));
      case BusinessOrderStatus.ready:
        addBtn('Hand to driver / Out for delivery', () => biz.markOutForDelivery(order.id));
      case BusinessOrderStatus.outForDelivery:
        addBtn('Mark delivered', () => biz.markDelivered(order.id));
      case BusinessOrderStatus.history:
        break;
    }
    return buttons;
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                color: _textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
