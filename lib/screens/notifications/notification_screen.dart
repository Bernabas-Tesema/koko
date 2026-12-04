import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';

import '../../core/navigation/app_transitions.dart';
import '../../widgets/state_widgets.dart';
import '../tracking/tracking_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF6F6F6);

  bool _loading = true;

  final List<_MessageGroup> _groups = [
    _MessageGroup(
      date: 'Today',
      messages: [
        _MessageItem(
          title: tr('Order Updates'),
          body: tr('Your order from Lake View Kitchen is now being prepared.'),
          time: '11:42 AM',
          unread: true,
          icon: Icons.delivery_dining_rounded,
        ),
        _MessageItem(
          title: tr('System Message'),
          body: tr('KOKO Delivery is now available in more areas around Arba Minch.'),
          time: '10:15 AM',
          unread: false,
          icon: Icons.info_outline_rounded,
        ),
      ],
    ),
    _MessageGroup(
      date: 'Yesterday',
      messages: [
        _MessageItem(
          title: tr('Promotions'),
          body: tr('Get 10% off today with coupon code KOKO10.'),
          time: '6:20 PM',
          unread: true,
          icon: Icons.local_offer_outlined,
        ),
        _MessageItem(
          title: tr('Order Updates'),
          body: tr('Your Secha Burger House order was delivered successfully.'),
          time: '2:08 PM',
          unread: false,
          icon: Icons.check_circle_outline_rounded,
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _textPrimary,
        ),
        title: Text(
          tr('Notifications'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const OrdersSkeleton()
          : _groups.isEmpty
              ? AppEmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: tr('No Notifications'),
                  message:
                      tr('Order updates, promotions, and system messages will show up here.'),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: _groups.map((group) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10, top: 8),
                          child: Text(
                            group.date,
                            style: AppText.style(
                              color: _textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        ...group.messages.map((message) => _NotificationCard(message: message)),
                      ],
                    );
                  }).toList(),
                ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.message});

  final _MessageItem message;

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(message.icon, color: _brand, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        message.title,
                        style: AppText.style(
                          color: _textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (message.unread)
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: _brand,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  message.body,
                  style: AppText.style(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                if (message.title == 'Order Updates') ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: FilledButton.icon(
                      onPressed: () => context.pushFadeSlide(
                        const TrackingScreen(
                          restaurantName: 'Lake View Kitchen',
                          orderSummary: '2 items · Tibs Special, Doro Wat',
                          initialStatus: OrderStatus.preparing,
                        ),
                      ),
                      icon: const Icon(Icons.delivery_dining_rounded, size: 16),
                      style: FilledButton.styleFrom(
                        backgroundColor: _brand,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      label: Text(
                        tr('Track delivery'),
                        style: AppText.style(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  message.time,
                  style: AppText.style(
                    color: _textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageGroup {
  const _MessageGroup({required this.date, required this.messages});

  final String date;
  final List<_MessageItem> messages;
}

class _MessageItem {
  const _MessageItem({
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    required this.icon,
  });

  final String title;
  final String body;
  final String time;
  final bool unread;
  final IconData icon;
}
