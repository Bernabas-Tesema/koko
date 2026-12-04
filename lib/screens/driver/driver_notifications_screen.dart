import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import 'driver_active_delivery_screen.dart';

class DriverNotificationsScreen extends StatelessWidget {
  const DriverNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();
    final items = driver.notifications;

    return Scaffold(
      backgroundColor: DriverUi.page,
      appBar: AppBar(
        backgroundColor: DriverUi.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(tr('Notifications'), style: DriverUi.title(size: 20)),
        actions: [
          TextButton(
            onPressed: items.isEmpty ? null : driver.markAllNotificationsRead,
            child: Text(tr('Mark all read'), style: DriverUi.button(color: DriverUi.brand, size: 13)),
          ),
        ],
      ),
      body: items.isEmpty
          ? Center(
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
                      child: const Icon(Icons.notifications_none_rounded, size: 34, color: DriverUi.brand),
                    ),
                    const SizedBox(height: 16),
                    Text(tr('No notifications'), style: DriverUi.title(size: 17)),
                    const SizedBox(height: 6),
                    Text(
                      tr('New requests, cancellations and admin updates appear here.'),
                      style: DriverUi.body(color: DriverUi.muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = items[i];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      driver.markNotificationRead(n.id);
                      if (n.orderId != null && driver.activeDelivery?.id == n.orderId) {
                        context.pushFadeSlide(DriverActiveDeliveryScreen(jobId: n.orderId!));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: DriverUi.cardDecoration(
                        radius: 16,
                        borderColor: n.read ? null : DriverUi.brand.withValues(alpha: 0.2),
                      ).copyWith(
                        color: n.read ? Colors.white : DriverUi.brand.withValues(alpha: 0.06),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title, style: DriverUi.title(size: 14)),
                          const SizedBox(height: 4),
                          Text(n.body, style: DriverUi.body(color: DriverUi.muted, size: 13)),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat('MMM d · HH:mm').format(n.createdAt),
                            style: DriverUi.label(size: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
