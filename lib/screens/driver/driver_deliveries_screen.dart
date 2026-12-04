import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import 'driver_active_delivery_screen.dart';
import 'driver_offer_detail_screen.dart';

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
        title: Text(tr('Deliveries'), style: DriverUi.title(size: 20)),
        bottom: TabBar(
          controller: _tabs,
          labelStyle: DriverUi.button(color: DriverUi.brand, size: 13),
          unselectedLabelStyle: DriverUi.label(size: 13),
          labelColor: DriverUi.brand,
          unselectedLabelColor: DriverUi.muted,
          indicatorColor: DriverUi.brand,
          indicatorWeight: 3,
          tabs: [
            Tab(text: active == null ? tr('Active') : tr('Active · 1')),
            Tab(text: offers.isEmpty ? 'Offers' : 'Offers · ${offers.length}'),
            Tab(text: tr('History')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          active == null
              ? _EmptyPane(
                  icon: Icons.local_shipping_outlined,
                  title: tr('No active delivery'),
                  message: tr('Accepted jobs appear here until completed.'),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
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
                                      Text(active.restaurantName, style: DriverUi.label()),
                                    ],
                                  ),
                                ),
                                DriverUi.softChip(text: active.status.label, color: DriverUi.accent),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(active.pickupAddress, style: DriverUi.body(size: 13)),
                            Text('to ${active.dropoffArea}', style: DriverUi.label()),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text('ETB ${active.feeEtb.toStringAsFixed(0)}', style: DriverUi.money(size: 14)),
                                const Spacer(),
                                Text(
                                  active.isCash
                                      ? 'Collect ETB ${active.cashToCollect.toStringAsFixed(0)}'
                                      : 'Prepaid',
                                  style: DriverUi.label(
                                    color: active.isCash ? DriverUi.accent : AppColors.success,
                                    size: 12,
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: DriverUi.muted),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
          !driver.isOnline
              ? _EmptyPane(
                  icon: Icons.wifi_off_rounded,
                  title: tr('You are offline'),
                  message: tr('Go online from Home to receive offers.'),
                )
              : offers.isEmpty
                  ? _EmptyPane(
                      icon: Icons.inbox_outlined,
                      title: tr('No offers'),
                      message: tr('New nearby deliveries will show here.'),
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
                              Text(
                                '${o.dropoffArea} · ${o.distanceKm.toStringAsFixed(1)} km · ~${o.etaMinutes} min',
                                style: DriverUi.label(),
                              ),
                              if (o.items.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  o.items.map((item) => '${item.quantity}× ${item.name}').join(' · '),
                                  style: DriverUi.body(size: 13),
                                ),
                              ],
                              const SizedBox(height: 8),
                              DriverUi.softChip(
                                text: o.isCash
                                    ? 'Cash · collect ETB ${o.cashToCollect.toStringAsFixed(0)}'
                                    : 'Prepaid · no cash to collect',
                                color: o.isCash ? DriverUi.accent : AppColors.success,
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                height: 42,
                                child: OutlinedButton(
                                  onPressed: () => context.pushFadeSlide(
                                    DriverOfferDetailScreen(jobId: o.id),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: DriverUi.ink,
                                    side: const BorderSide(color: Color(0xFFE8E8E8)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                  child: Text(
                                    tr('View request details'),
                                    style: DriverUi.button(color: DriverUi.ink, size: 13),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => driver.declineOffer(o.id),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.error,
                                        side: BorderSide(color: AppColors.error.withValues(alpha: 0.35)),
                                        minimumSize: const Size.fromHeight(46),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                      child: Text(tr('Reject'), style: DriverUi.button(color: AppColors.error, size: 14)),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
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
                                        minimumSize: const Size.fromHeight(46),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                      child: Text(tr('Accept'), style: DriverUi.button(size: 14)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
          history.isEmpty
              ? _EmptyPane(
                  icon: Icons.history,
                  title: tr('No history yet'),
                  message: tr('Completed deliveries appear here.'),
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
                              color: (h.status == DeliveryStatus.delivered
                                      ? AppColors.success
                                      : AppColors.error)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              h.status == DeliveryStatus.delivered
                                  ? Icons.check_rounded
                                  : Icons.close_rounded,
                              color: h.status == DeliveryStatus.delivered
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(h.orderNumber, style: DriverUi.title(size: 14)),
                                Text(
                                  '${h.restaurantName} · ${h.dropoffArea}',
                                  style: DriverUi.label(),
                                ),
                                Text(
                                  h.completedAt != null
                                      ? DateFormat('MMM d · HH:mm').format(h.completedAt!)
                                      : h.status.label,
                                  style: DriverUi.label(size: 11),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                h.status == DeliveryStatus.delivered
                                    ? 'ETB ${h.feeEtb.toStringAsFixed(0)}'
                                    : h.status.label,
                                style: h.status == DeliveryStatus.delivered
                                    ? DriverUi.money(size: 14)
                                    : DriverUi.label(color: AppColors.error),
                              ),
                              if (h.rating != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.star_rounded, size: 14, color: AppColors.star),
                                    Text(h.rating!.toStringAsFixed(1), style: DriverUi.label(size: 11)),
                                  ],
                                ),
                            ],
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
            Text(tr(title), style: DriverUi.title(size: 17), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(tr(message), style: DriverUi.body(color: DriverUi.muted), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
