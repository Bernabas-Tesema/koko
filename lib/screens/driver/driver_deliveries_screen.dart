import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import 'driver_active_delivery_screen.dart';

class DriverDeliveriesScreen extends StatefulWidget {
  const DriverDeliveriesScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<DriverDeliveriesScreen> createState() => _DriverDeliveriesScreenState();
}

class _DriverDeliveriesScreenState extends State<DriverDeliveriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final active = driver.activeDelivery;
    final offers = driver.availableOffers;
    final history = driver.deliveryHistory;
    final bottomPad = widget.embedded ? 110.0 : 28.0;

    return Scaffold(
      backgroundColor: DriverUi.page,
      appBar: AppBar(
        backgroundColor: DriverUi.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: !widget.embedded,
        title: Text('Deliveries', style: DriverUi.title(size: 20)),
        bottom: TabBar(
          controller: _tabs,
          labelStyle: DriverUi.button(color: DriverUi.brand, size: 13),
          unselectedLabelStyle: DriverUi.label(size: 13),
          labelColor: DriverUi.brand,
          unselectedLabelColor: DriverUi.muted,
          indicatorColor: DriverUi.brand,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Offers'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          active == null
              ? _EmptyPane(
                  icon: Icons.local_shipping_outlined,
                  title: 'No active delivery',
                  message: 'Accepted jobs appear here until completed.',
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPad),
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => context.pushFadeSlide(
                        DriverActiveDeliveryScreen(jobId: active.id),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: DriverUi.cardDecoration(
                          borderColor: DriverUi.accent.withValues(alpha: 0.25),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: DriverUi.brand.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.delivery_dining_rounded, color: DriverUi.brand),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(active.orderNumber, style: DriverUi.title(size: 15)),
                                  Text(
                                    '${active.status.label} · ${active.restaurantName}',
                                    style: DriverUi.label(),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded, color: DriverUi.muted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
          !driver.isOnline
              ? const _EmptyPane(
                  icon: Icons.wifi_off_rounded,
                  title: 'You are offline',
                  message: 'Go online from Home to receive offers.',
                )
              : offers.isEmpty
                  ? const _EmptyPane(
                      icon: Icons.inbox_outlined,
                      title: 'No offers',
                      message: 'New nearby deliveries will show here.',
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPad),
                      itemCount: offers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final o = offers[i];
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: DriverUi.cardDecoration(radius: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(o.orderNumber, style: DriverUi.title(size: 15)),
                                  const Spacer(),
                                  Text('ETB ${o.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 15)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(o.restaurantName, style: DriverUi.subtitle(color: DriverUi.ink)),
                              Text('${o.dropoffArea} · ${o.distanceKm.toStringAsFixed(1)} km', style: DriverUi.label()),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: FilledButton(
                                  onPressed: () async {
                                    final err = await driver.claimOffer(o.id);
                                    if (!context.mounted) return;
                                    if (err != null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err, style: DriverUi.body(color: Colors.white))),
                                      );
                                    }
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: DriverUi.brand,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  child: Text('Accept', style: DriverUi.button(size: 14)),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
          history.isEmpty
              ? const _EmptyPane(
                  icon: Icons.history,
                  title: 'No history yet',
                  message: 'Completed deliveries appear here.',
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPad),
                  itemCount: history.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final h = history[i];
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: DriverUi.cardDecoration(radius: 16),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.check_rounded, color: AppColors.success),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(h.orderNumber, style: DriverUi.title(size: 14)),
                                Text(
                                  '${h.restaurantName} · ${h.completedAt != null ? DateFormat('MMM d · HH:mm').format(h.completedAt!) : ''}',
                                  style: DriverUi.label(),
                                ),
                              ],
                            ),
                          ),
                          Text('ETB ${h.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 14)),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: DriverUi.brand.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: DriverUi.brand),
            ),
            const SizedBox(height: 16),
            Text(title, style: DriverUi.title(size: 17), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message, style: DriverUi.body(color: DriverUi.muted), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
