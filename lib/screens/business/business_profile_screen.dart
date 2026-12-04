import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import '../auth/login_screen.dart';
import '../profile/settings_screen.dart';
import '../profile/support_screen.dart';
import 'business_analytics_screen.dart';
import 'business_notifications_screen.dart';
import 'business_promotions_screen.dart';
import 'business_restaurant_screen.dart';
import 'business_reviews_screen.dart';

class BusinessProfileScreen extends StatelessWidget {
  const BusinessProfileScreen({super.key});

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF6F6F6);

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final auth = context.watch<AuthProvider>();
    final ownerName = biz.ownerName.isNotEmpty
        ? biz.ownerName
        : (auth.fullName.isNotEmpty ? auth.fullName : 'Restaurant Owner');
    final ownerContact = auth.phone.isNotEmpty ? auth.phone : biz.phone;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          tr('Profile'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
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
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: _brand.withValues(alpha: 0.15),
                  child: Text(
                    ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'R',
                    style: AppText.style(
                      color: _brand,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ownerName,
                        style: AppText.style(
                          color: _textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ownerContact,
                        style: AppText.style(
                          color: _textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _brand.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tr('Restaurant'),
                              style: AppText.style(
                                color: _brand,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.star_rounded, size: 16, color: _brand),
                          const SizedBox(width: 2),
                          Text(
                            biz.averageReviewRating.toStringAsFixed(1),
                            style: AppText.style(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined, color: _brand),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Earnings wallet'),
                        style: AppText.style(
                          color: _textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'ETB ${biz.walletBalance.toStringAsFixed(0)}',
                        style: AppText.style(
                          color: _textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  tr('Net after commission'),
                  style: AppText.style(
                    color: _textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _MenuTile(
                  icon: Icons.notifications_none_rounded,
                  title: tr('Notifications'),
                  subtitle: biz.unreadNotificationCount > 0
                      ? '${biz.unreadNotificationCount} unread'
                      : 'Orders, drivers & announcements',
                  onTap: () => context.pushFadeSlide(
                    const BusinessNotificationsScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.storefront_outlined,
                  title: biz.restaurantName,
                  subtitle: biz.cuisineInfo.isNotEmpty
                      ? biz.cuisineInfo
                      : 'Restaurant details & hours',
                  onTap: () => context.pushFadeSlide(
                    const BusinessRestaurantScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.rate_review_outlined,
                  title: tr('Customer reviews'),
                  subtitle: '${biz.reviews.length} reviews · reply & improve',
                  onTap: () => context.pushFadeSlide(
                    const BusinessReviewsScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.local_offer_outlined,
                  title: tr('Promotions'),
                  subtitle: tr('Discounts & free delivery offers'),
                  onTap: () => context.pushFadeSlide(
                    const BusinessPromotionsScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.insights_outlined,
                  title: tr('Analytics'),
                  subtitle: tr('Revenue & performance'),
                  onTap: () => context.pushFadeSlide(
                    const BusinessAnalyticsScreen(),
                  ),
                ),
                SwitchListTile.adaptive(
                  secondary: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _brand.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.event_busy_outlined, color: _brand),
                  ),
                  title: Text(
                    tr('Temporary closure'),
                    style: AppText.style(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    tr('Close the restaurant for a short period'),
                    style: AppText.style(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: biz.temporaryClosure,
                  activeThumbColor: _brand,
                  onChanged: (v) => biz.setTemporaryClosure(v),
                ),
                SwitchListTile.adaptive(
                  secondary: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _brand.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.pause_circle_outline, color: _brand),
                  ),
                  title: Text(
                    tr('Pause new orders'),
                    style: AppText.style(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    tr('Stop accepting new customer orders'),
                    style: AppText.style(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: biz.pauseNewOrders,
                  activeTrackColor: const Color(0xFFEF4444),
                  onChanged: (v) => biz.setPauseNewOrders(v),
                ),
                _MenuTile(
                  icon: Icons.settings_outlined,
                  title: tr('Settings'),
                  onTap: () => context.pushFadeSlide(const SettingsScreen()),
                ),
                _MenuTile(
                  icon: Icons.support_agent_outlined,
                  title: tr('Support'),
                  onTap: () => context.pushFadeSlide(const SupportScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () {
              context.read<AuthProvider>().logout();
              context.read<CartProvider>().clear();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
              side: const BorderSide(color: Color(0xFFEF4444)),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              tr('Logout'),
              style: AppText.style(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFF06C167).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: const Color(0xFF06C167)),
      ),
      title: Text(tr(title),
        style: AppText.style(
          color: const Color(0xFF222222),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppText.style(
                color: const Color(0xFF666666),
                fontSize: 12,
              ),
            ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
