import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/business_provider.dart';
import '../../widgets/state_widgets.dart';
import 'business_order_detail_screen.dart';

class BusinessOrdersScreen extends StatefulWidget {
  const BusinessOrdersScreen({super.key});

  @override
  State<BusinessOrdersScreen> createState() => _BusinessOrdersScreenState();
}

class _BusinessOrdersScreenState extends State<BusinessOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabs = [
    'New',
    'Accepted',
    'Preparing',
    'Ready for Pickup',
    'Completed',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<BusinessOrder> _itemsForTab(BusinessProvider biz, int index) {
    switch (index) {
      case 0:
        return biz.ordersByStatus(BusinessOrderStatus.neu);
      case 1:
        return biz.ordersByStatus(BusinessOrderStatus.accepted);
      case 2:
        return biz.ordersByStatus(BusinessOrderStatus.preparing);
      case 3:
        return [
          ...biz.ordersByStatus(BusinessOrderStatus.ready),
          ...biz.ordersByStatus(BusinessOrderStatus.pickedUp),
        ];
      case 4:
        return biz.ordersByStatus(BusinessOrderStatus.completed);
      case 5:
        return [
          ...biz.ordersByStatus(BusinessOrderStatus.cancelled),
          ...biz.ordersByStatus(BusinessOrderStatus.rejected),
        ];
      default:
        return const [];
    }
  }

  Future<void> _reject(BusinessProvider biz, String id) async {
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
    if (ok == true && mounted) {
      final err = biz.rejectOrder(id, reason: controller.text.trim());
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final items = _itemsForTab(biz, _tabController.index);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'Orders',
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicator: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [for (final t in _tabs) Tab(text: t)],
              ),
            ),
          ),
        ),
      ),
      body: items.isEmpty
          ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders',
              message: 'Orders in this stage will appear here.',
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => biz.refreshFromApi(),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                itemCount: items.length,
                itemBuilder: (_, i) => _OrderCard(
                  order: items[i],
                  onOpen: () => context.pushFadeSlide(
                    BusinessOrderDetailScreen(orderId: items[i].id),
                  ),
                  onAccept: () => biz.acceptOrder(items[i].id),
                  onReject: () => _reject(biz, items[i].id),
                  onPrepare: () => biz.startPreparing(items[i].id),
                  onReady: () => biz.markReady(items[i].id),
                ),
              ),
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.onOpen,
    required this.onAccept,
    required this.onReject,
    required this.onPrepare,
    required this.onReady,
  });

  final BusinessOrder order;
  final VoidCallback onOpen;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onPrepare;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final highlight = order.status == BusinessOrderStatus.neu;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: highlight ? Border.all(color: AppColors.accent.withValues(alpha: 0.4)) : null,
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      order.orderNumber,
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 8),
                    _chip(order.statusLabel),
                    const Spacer(),
                    Text(
                      DateFormat('MMM d · HH:mm').format(order.placedAt),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(order.customerName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                for (final item in order.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${item.name} ×${item.quantity}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Item subtotal  ETB ${order.subtotal.toStringAsFixed(0)}',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                Text(
                  'Delivery fee  ETB ${order.deliveryFee.toStringAsFixed(0)}  (not restaurant revenue)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  'Restaurant revenue  ETB ${order.restaurantRevenue.toStringAsFixed(0)}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (order.notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Note: ${order.notes}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.accent,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  '${order.paymentMethod} · ${order.paymentStatus}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppColors.textSecondary),
                ),
                if (order.status == BusinessOrderStatus.neu) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onReject,
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: onAccept,
                          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                          child: const Text('Accept'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (order.status == BusinessOrderStatus.accepted) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onPrepare,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                      child: const Text('Start preparing'),
                    ),
                  ),
                ],
                if (order.status == BusinessOrderStatus.preparing) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onReady,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                      child: const Text('Ready for pickup'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
