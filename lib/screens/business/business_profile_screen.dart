import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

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
          'Profile',
          style: GoogleFonts.plusJakartaSans(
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
                  backgroundColor: _orange.withValues(alpha: 0.15),
                  child: Text(
                    ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'R',
                    style: GoogleFonts.plusJakartaSans(
                      color: _orange,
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
                        style: GoogleFonts.plusJakartaSans(
                          color: _textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ownerContact,
                        style: GoogleFonts.plusJakartaSans(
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
                              color: _orange.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Restaurant',
                              style: GoogleFonts.plusJakartaSans(
                                color: _orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.star_rounded, size: 16, color: _orange),
                          const SizedBox(width: 2),
                          Text(
                            biz.averageReviewRating.toStringAsFixed(1),
                            style: GoogleFonts.plusJakartaSans(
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
                const Icon(Icons.account_balance_wallet_outlined, color: _orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Earnings wallet',
                        style: GoogleFonts.plusJakartaSans(
                          color: _textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'ETB ${biz.walletBalance.toStringAsFixed(0)}',
                        style: GoogleFonts.plusJakartaSans(
                          color: _textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Net after commission',
                  style: GoogleFonts.plusJakartaSans(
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
                  title: 'Notifications',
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
                  title: 'Customer reviews',
                  subtitle: '${biz.reviews.length} reviews · reply & improve',
                  onTap: () => context.pushFadeSlide(
                    const BusinessReviewsScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.local_offer_outlined,
                  title: 'Promotions',
                  subtitle: 'Discounts & free delivery offers',
                  onTap: () => context.pushFadeSlide(
                    const BusinessPromotionsScreen(),
                  ),
                ),
                _MenuTile(
                  icon: Icons.insights_outlined,
                  title: 'Analytics',
                  subtitle: 'Revenue & performance',
                  onTap: () => context.pushFadeSlide(
                    const BusinessAnalyticsScreen(),
                  ),
                ),
                SwitchListTile.adaptive(
                  secondary: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.event_busy_outlined, color: _orange),
                  ),
                  title: Text(
                    'Temporary closure',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Close the restaurant for a short period',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: biz.temporaryClosure,
                  activeThumbColor: _orange,
                  onChanged: (v) => biz.setTemporaryClosure(v),
                ),
                SwitchListTile.adaptive(
                  secondary: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.pause_circle_outline, color: _orange),
                  ),
                  title: Text(
                    'Pause new orders',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Stop accepting new customer orders',
                    style: GoogleFonts.plusJakartaSans(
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
                  title: 'Settings',
                  onTap: () => context.pushFadeSlide(const SettingsScreen()),
                ),
                _MenuTile(
                  icon: Icons.support_agent_outlined,
                  title: 'Support',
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
              'Logout',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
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
          color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: const Color(0xFFF59E0B)),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF222222),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF666666),
                fontSize: 12,
              ),
            ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
