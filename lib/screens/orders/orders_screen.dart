import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import '../../widgets/state_widgets.dart';
import '../tracking/tracking_screen.dart';
import 'remote_orders_view.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF6F6F6);

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Active', 'Completed', 'Cancelled'];
    final current = labels[_tabController.index];
    final auth = context.watch<AuthProvider>();
    if (auth.isRemote) return const RemoteOrdersView();
    final business = context.watch<BusinessProvider>();
    final mine = business.ordersForPhone(auth.phone);
    final items = [
      for (final order in mine)
        if (_bucket(order) == current)
          _OrderItem(
            id: order.id,
            restaurant: order.restaurantLabel,
            items: '${order.itemCount} items · ${order.itemsSummary}',
            price: 'ETB ${order.total.toStringAsFixed(0)}',
            status: _customerStatus(order),
          ),
    ];

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          tr('Orders'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 22,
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
                indicator: BoxDecoration(
                  color: _brand,
                  borderRadius: BorderRadius.circular(12),
                ),
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: _textSecondary,
                labelStyle: AppText.style(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
                unselectedLabelStyle: AppText.style(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(text: tr('Active')),
                  Tab(text: tr('Completed')),
                  Tab(text: tr('Cancelled')),
                ],
              ),
            ),
          ),
        ),
      ),
      body: items.isEmpty
              ? AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: tr('No Orders'),
                  message:
                      tr('No tasty orders here yet. Your cancelled orders will appear in this section.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  itemCount: items.length,
                  itemBuilder: (_, index) => _OrderCard(order: items[index]),
                ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final _OrderItem order;

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final delivered = order.status == 'Delivered';
    final cancelled = order.status == 'Cancelled';
    final statusColor = cancelled
        ? const Color(0xFFEF4444)
        : delivered
            ? const Color(0xFF22C55E)
            : _brand;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.restaurant,
                  style: AppText.style(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status,
                  style: AppText.style(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.items,
            style: AppText.style(
              color: _textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                order.price,
                style: AppText.style(
                  color: _textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (!order.canTrack)
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    tr('Order Again'),
                    style: AppText.style(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          if (order.canTrack) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => context.pushFadeSlide(
                  TrackingScreen(
                    orderId: order.id,
                    restaurantName: order.restaurant,
                    orderSummary: order.items,
                  ),
                ),
                icon: const Icon(Icons.delivery_dining_rounded),
                style: FilledButton.styleFrom(
                  backgroundColor: _brand,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                label: Text(
                  tr('Track delivery'),
                  style: AppText.style(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _bucket(BusinessOrder order) {
  switch (order.status) {
    case BusinessOrderStatus.completed:
      return 'Completed';
    case BusinessOrderStatus.cancelled:
    case BusinessOrderStatus.rejected:
      return 'Cancelled';
    case BusinessOrderStatus.neu:
    case BusinessOrderStatus.accepted:
    case BusinessOrderStatus.preparing:
    case BusinessOrderStatus.ready:
    case BusinessOrderStatus.pickedUp:
      return 'Active';
  }
}

String _customerStatus(BusinessOrder order) {
  switch (order.status) {
    case BusinessOrderStatus.neu:
      return 'Waiting for restaurant';
    case BusinessOrderStatus.accepted:
      return 'Accepted';
    case BusinessOrderStatus.preparing:
      return 'Preparing';
    case BusinessOrderStatus.ready:
      return order.driverName == null ? tr('Finding a driver') : tr('Driver coming');
    case BusinessOrderStatus.pickedUp:
      return order.driverStatus ?? 'On the way';
    case BusinessOrderStatus.completed:
      return 'Delivered';
    case BusinessOrderStatus.cancelled:
      return 'Cancelled';
    case BusinessOrderStatus.rejected:
      return 'Rejected';
  }
}

class _OrderItem {
  const _OrderItem({
    required this.id,
    required this.restaurant,
    required this.items,
    required this.price,
    required this.status,
  });

  final String id;
  final String restaurant;
  final String items;
  final String price;
  final String status;

  bool get canTrack =>
      status != 'Delivered' && status != 'Cancelled' && status != 'Rejected';
}
