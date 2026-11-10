import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/business_provider.dart';
import 'business_analytics_screen.dart';
import 'business_notifications_screen.dart';
import 'business_order_detail_screen.dart';
import 'business_restaurant_screen.dart';

class BusinessHomeScreen extends StatefulWidget {
  const BusinessHomeScreen({super.key});

  @override
  State<BusinessHomeScreen> createState() => _BusinessHomeScreenState();
}

class _BusinessHomeScreenState extends State<BusinessHomeScreen> {
  Future<void> _onRefresh() async {
    await context.read<BusinessProvider>().refreshFromApi();
  }

  Future<void> _rejectDialog(BusinessProvider biz, String orderId) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject order?', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Reason required (e.g. out of ingredients)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final err = biz.transitionOrder(
        orderId,
        BusinessOrderStatus.rejected,
        note: controller.text.trim(),
      );
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final pending = biz.pendingOrders;
    final recent = biz.recentHistory.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(biz: biz),
                      const SizedBox(height: 14),
                      _OpenToggle(biz: biz),
                      const SizedBox(height: 16),
                      const _FlowStrip(),
                      const SizedBox(height: 16),
                      Text(
                        "Today's overview",
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _Stat(
                              label: "Today's sales",
                              value: 'ETB ${biz.todaySalesEtb.toStringAsFixed(0)}',
                              icon: Icons.payments_outlined,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _Stat(
                              label: 'Orders',
                              value: '${biz.todayOrdersCount}',
                              icon: Icons.receipt_long_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _Stat(
                              label: 'Pending',
                              value: '${biz.todayPendingCount}',
                              icon: Icons.hourglass_top_rounded,
                              highlight: biz.todayPendingCount > 0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _Stat(
                              label: 'Completed',
                              value: '${biz.todayCompletedCount}',
                              icon: Icons.check_circle_outline,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _Stat(
                              label: 'Avg order',
                              value: 'ETB ${biz.todayAvgOrderValue.toStringAsFixed(0)}',
                              icon: Icons.trending_up_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            'New Orders',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          if (pending.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${pending.length}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (pending.isEmpty)
                        _EmptyCard('No new orders right now')
                      else
                        ...pending.map(
                          (o) => _PendingCard(
                            order: o,
                            onAccept: () => biz.acceptOrder(o.id),
                            onReject: () => _rejectDialog(biz, o.id),
                            onOpen: () => context.pushFadeSlide(
                              BusinessOrderDetailScreen(orderId: o.id),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'In the kitchen',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (biz.kitchenOrders.isEmpty)
                        _EmptyCard('Accepted orders show here until a driver picks them up')
                      else
                        ...biz.kitchenOrders.map(
                          (order) => _KitchenCard(
                            order: order,
                            onNext: () {
                              final next = switch (order.status) {
                                BusinessOrderStatus.accepted => biz.startPreparing(order.id),
                                BusinessOrderStatus.preparing => biz.markReady(order.id),
                                _ => null,
                              };
                              if (next != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(next)),
                                );
                              }
                            },
                            onOpen: () => context.pushFadeSlide(
                              BusinessOrderDetailScreen(orderId: order.id),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'Quick actions',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.restaurant_menu_rounded,
                              label: 'Manage Menu',
                              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Use the Menu tab below')),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.receipt_long_rounded,
                              label: 'View Orders',
                              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Use the Orders tab below')),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.insights_rounded,
                              label: 'Sales Report',
                              onTap: () => context.pushFadeSlide(
                                const BusinessAnalyticsScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            'Recent history',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.pushFadeSlide(
                              const BusinessRestaurantScreen(),
                            ),
                            child: Text(
                              'Restaurant',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (recent.isEmpty)
                        _EmptyCard('No recent orders')
                      else
                        ...recent.map(
                          (o) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            onTap: () => context.pushFadeSlide(
                              BusinessOrderDetailScreen(orderId: o.id),
                            ),
                            title: Text(
                              '${o.orderNumber} · ${o.customerName}',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${o.statusLabel} · ETB ${o.restaurantRevenue.toStringAsFixed(0)}',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Text(
                              DateFormat('HH:mm').format(o.placedAt),
                              style: GoogleFonts.plusJakartaSans(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 110),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowStrip extends StatelessWidget {
  const _FlowStrip();

  @override
  Widget build(BuildContext context) {
    const steps = ['Customer', 'Kitchen', 'Driver', 'Door'];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2118),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How an order moves',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: Divider(color: Color(0xFFF59E0B), thickness: 2),
                    ),
                  ),
                Column(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF59E0B),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF2A2118),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      steps[i],
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _KitchenCard extends StatelessWidget {
  const _KitchenCard({
    required this.order,
    required this.onNext,
    required this.onOpen,
  });

  final BusinessOrder order;
  final VoidCallback onNext;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ready = order.status == BusinessOrderStatus.ready;
    final action = switch (order.status) {
      BusinessOrderStatus.accepted => 'Start cooking',
      BusinessOrderStatus.preparing => 'Ready for driver',
      _ => 'Waiting for driver',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3E6D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.orderNumber} · ${order.customerName}',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                order.status.label,
                style: GoogleFonts.plusJakartaSans(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            order.itemsSummary,
            style: GoogleFonts.plusJakartaSans(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if ((order.driverStatus ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Driver · ${order.driverStatus}',
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton(onPressed: onOpen, child: const Text('Details')),
              const Spacer(),
              FilledButton(
                onPressed: ready ? null : onNext,
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                child: Text(action),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.biz});
  final BusinessProvider biz;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.network(
            biz.logoUrl,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 48,
              height: 48,
              color: AppColors.primary.withValues(alpha: 0.15),
              child: const Icon(Icons.storefront_rounded, color: AppColors.primary),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                biz.restaurantName,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                biz.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => context.pushFadeSlide(const BusinessNotificationsScreen()),
          icon: Badge(
            isLabelVisible: biz.unreadNotificationCount > 0,
            label: Text('${biz.unreadNotificationCount}'),
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          child: Text(
            biz.ownerName.isNotEmpty ? biz.ownerName[0].toUpperCase() : 'R',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _OpenToggle extends StatelessWidget {
  const _OpenToggle({required this.biz});
  final BusinessProvider biz;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Icon(
            biz.storeOpen ? Icons.storefront_rounded : Icons.store_mall_directory_outlined,
            color: biz.storeOpen ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              biz.storeOpen ? 'Open for orders' : 'Closed',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
          Switch.adaptive(
            value: biz.storeOpen,
            activeThumbColor: AppColors.primary,
            onChanged: (_) => biz.toggleOpen(),
          ),
        ],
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
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: highlight ? AppColors.accent : AppColors.primary),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.order,
    required this.onAccept,
    required this.onReject,
    required this.onOpen,
  });

  final BusinessOrder order;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      order.orderNumber,
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat('HH:mm').format(order.placedAt),
                      style: GoogleFonts.plusJakartaSans(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Text(order.customerName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  order.itemsSummary,
                  style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  'Items ETB ${order.subtotal.toStringAsFixed(0)} · Delivery ETB ${order.deliveryFee.toStringAsFixed(0)}',
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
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
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
      ),
    );
  }
}
