import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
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
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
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
    final biz = context.watch<BusinessProvider>();
    const statuses = [
      BusinessOrderStatus.neu,
      BusinessOrderStatus.preparing,
      BusinessOrderStatus.ready,
      BusinessOrderStatus.outForDelivery,
      BusinessOrderStatus.history,
    ];
    final status = statuses[_tabController.index];
    final items = biz.ordersByStatus(status);

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          'Orders',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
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
                  color: _orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: _textSecondary,
                labelStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'New'),
                  Tab(text: 'Preparing'),
                  Tab(text: 'Ready'),
                  Tab(text: 'On way'),
                  Tab(text: 'History'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: items.isEmpty
          ? AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders',
              message: _emptyMessage(status),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
              itemCount: items.length,
              itemBuilder: (_, index) => _BusinessOrderCard(order: items[index]),
            ),
    );
  }

  String _emptyMessage(BusinessOrderStatus status) {
    switch (status) {
      case BusinessOrderStatus.neu:
        return 'New incoming orders will appear here for you to accept.';
      case BusinessOrderStatus.preparing:
        return 'Accepted orders you are preparing will show up here.';
      case BusinessOrderStatus.ready:
        return 'Orders ready for pickup will appear in this tab.';
      case BusinessOrderStatus.outForDelivery:
        return 'Orders out with a driver will appear here.';
      case BusinessOrderStatus.history:
        return 'Completed and rejected orders will be listed here.';
    }
  }
}

class _BusinessOrderCard extends StatelessWidget {
  const _BusinessOrderCard({required this.order});

  final BusinessOrder order;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  String _timeAgo(DateTime time) {
    final mins = DateTime.now().difference(time).inMinutes;
    if (mins < 1) return 'Just now';
    if (mins < 60) return '${mins}m ago';
    final hours = mins ~/ 60;
    if (hours < 24) return '${hours}h ago';
    return '${hours ~/ 24}d ago';
  }

  Color _chipColor() {
    switch (order.status) {
      case BusinessOrderStatus.neu:
        return _orange;
      case BusinessOrderStatus.preparing:
        return const Color(0xFF3B82F6);
      case BusinessOrderStatus.ready:
        return const Color(0xFF22C55E);
      case BusinessOrderStatus.outForDelivery:
        return const Color(0xFF8B5CF6);
      case BusinessOrderStatus.history:
        if (order.historyKind == BusinessOrderHistoryKind.rejected ||
            order.historyKind == BusinessOrderHistoryKind.cancelled) {
          return const Color(0xFFEF4444);
        }
        return _textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.read<BusinessProvider>();
    final chip = _chipColor();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.pushFadeSlide(
          BusinessOrderDetailScreen(orderId: order.id),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    order.orderNumber,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: chip.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      order.statusLabel,
                      style: GoogleFonts.plusJakartaSans(
                        color: chip,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _timeAgo(order.placedAt),
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                order.customerName,
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                order.itemsSummary,
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'ETB ${order.total.toStringAsFixed(0)}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              if ((order.status == BusinessOrderStatus.ready ||
                      order.status == BusinessOrderStatus.outForDelivery) &&
                  order.driverNote != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.delivery_dining_rounded,
                        size: 18,
                        color: Color(0xFF22C55E),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.driverNote!,
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF166534),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (order.status != BusinessOrderStatus.history) ...[
                const SizedBox(height: 12),
                _Actions(order: order, biz: biz),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.order, required this.biz});

  final BusinessOrder order;
  final BusinessProvider biz;

  static const Color _orange = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    switch (order.status) {
      case BusinessOrderStatus.neu:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => biz.rejectOrder(order.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side: const BorderSide(color: Color(0xFFEF4444)),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Reject',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () => biz.acceptOrder(order.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Accept',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        );
      case BusinessOrderStatus.preparing:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => biz.markReady(order.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Mark Ready',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        );
      case BusinessOrderStatus.ready:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => biz.markOutForDelivery(order.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22C55E),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Hand to driver',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        );
      case BusinessOrderStatus.outForDelivery:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => biz.markDelivered(order.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Mark delivered',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        );
      case BusinessOrderStatus.history:
        return const SizedBox.shrink();
    }
  }
}
