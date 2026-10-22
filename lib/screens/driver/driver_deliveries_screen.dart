import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/state_widgets.dart';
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: !widget.embedded,
        title: Text(
          'Deliveries',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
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
              ? const AppEmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No active delivery',
                  message: 'Accepted jobs appear here until completed.',
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, widget.embedded ? 110 : 28),
                  children: [
                    ListTile(
                      tileColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      title: Text(active.orderNumber, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800)),
                      subtitle: Text('${active.status.label} · ${active.restaurantName}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushFadeSlide(
                        DriverActiveDeliveryScreen(jobId: active.id),
                      ),
                    ),
                  ],
                ),
          !driver.isOnline
              ? const AppEmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: 'You are offline',
                  message: 'Go online from Home to receive offers.',
                )
              : offers.isEmpty
                  ? const AppEmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'No offers',
                      message: 'New nearby deliveries will show here.',
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, widget.embedded ? 110 : 28),
                      itemCount: offers.length,
                      itemBuilder: (_, i) {
                        final o = offers[i];
                        return Card(
                          child: ListTile(
                            title: Text('${o.orderNumber} · ${o.restaurantName}'),
                            subtitle: Text('${o.dropoffArea} · ETB ${o.feeEtb.toStringAsFixed(0)}'),
                            trailing: FilledButton(
                              onPressed: () async {
                                final err = await driver.claimOffer(o.id);
                                if (!context.mounted) return;
                                if (err != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                                }
                              },
                              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                              child: const Text('Accept'),
                            ),
                          ),
                        );
                      },
                    ),
          history.isEmpty
              ? const AppEmptyState(
                  icon: Icons.history,
                  title: 'No history yet',
                  message: 'Completed deliveries appear here.',
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, widget.embedded ? 110 : 28),
                  itemCount: history.length,
                  itemBuilder: (_, i) {
                    final h = history[i];
                    return ListTile(
                      title: Text(h.orderNumber, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${h.restaurantName} · ${h.completedAt != null ? DateFormat('MMM d · HH:mm').format(h.completedAt!) : ''}',
                      ),
                      trailing: Text(
                        'ETB ${h.feeEtb.toStringAsFixed(0)}',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
