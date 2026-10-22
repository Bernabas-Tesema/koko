import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/business_provider.dart';
import '../../widgets/state_widgets.dart';
import 'business_order_detail_screen.dart';

class BusinessNotificationsScreen extends StatelessWidget {
  const BusinessNotificationsScreen({super.key});

  String _labelFor(String type) {
    switch (type) {
      case 'new_order':
        return 'New orders';
      case 'order_status':
        return 'Order updates';
      case 'driver_assigned':
        return 'Driver assigned';
      case 'driver_arrived':
        return 'Driver arrived';
      case 'payment':
        return 'Payment updates';
      case 'admin':
        return 'Admin announcements';
      default:
        return 'Notifications';
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'new_order':
        return Icons.notifications_active_rounded;
      case 'driver_assigned':
      case 'driver_arrived':
        return Icons.delivery_dining_rounded;
      case 'payment':
        return Icons.payments_outlined;
      case 'admin':
        return Icons.campaign_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final items = biz.notifications;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'Notifications',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: items.isEmpty ? null : () => biz.markAllNotificationsRead(),
            child: Text(
              'Mark all read',
              style: GoogleFonts.plusJakartaSans(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: items.isEmpty
          ? const AppEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications',
              message: 'New orders, driver updates and announcements appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = items[i];
                return Material(
                  color: n.read ? Colors.white : AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      biz.markNotificationRead(n.id);
                      if (n.orderId != null) {
                        context.pushFadeSlide(
                          BusinessOrderDetailScreen(orderId: n.orderId!),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            child: Icon(_iconFor(n.type), color: AppColors.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _labelFor(n.type),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                Text(
                                  n.title,
                                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  n.body,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('MMM d · HH:mm').format(n.createdAt),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!n.read)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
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
