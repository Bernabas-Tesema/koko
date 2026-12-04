import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../widgets/state_widgets.dart';
import '../auth/login_screen.dart';
import '../favorites/favorites_tab.dart';
import '../orders/orders_screen.dart';
import 'addresses_screen.dart';
import 'coupons_screen.dart';
import 'settings_screen.dart';
import 'support_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _background = Color(0xFFF6F6F6);

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = MockData.user;

    if (_loading) {
      return const Scaffold(
        backgroundColor: _background,
        body: SafeArea(child: ProfileSkeleton()),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          tr('Profile'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF000000), Color(0xFF262626)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF262626).withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundImage: NetworkImage(user.avatarUrl),
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: AppText.style(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.phone,
                        style: AppText.style(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: AppText.style(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _MenuSection(
            children: [
              _MenuTile(
                icon: Icons.receipt_long_rounded,
                title: tr('My Orders'),
                onTap: () => _push(context, const OrdersScreen()),
              ),
              _MenuTile(
                icon: Icons.location_on_rounded,
                title: tr('Addresses'),
                onTap: () => _push(context, const AddressesScreen()),
              ),
              _MenuTile(
                icon: Icons.payments_rounded,
                title: tr('Payment Methods'),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (ctx) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.account_balance_wallet_rounded),
                          title: Text(tr('Pay online with Chapa')),
                          subtitle: Text(tr('telebirr · CBE Birr · M-Pesa · Amole · Card')),
                        ),
                        ListTile(
                          leading: const Icon(Icons.payments_outlined),
                          title: Text(tr('Cash on delivery')),
                          subtitle: Text(tr('Pay the courier when your food arrives')),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
              _MenuTile(
                icon: Icons.favorite_rounded,
                title: tr('Favorites'),
                onTap: () => _push(context, const FavoritesTab()),
              ),
              _MenuTile(
                icon: Icons.local_offer_rounded,
                title: tr('Coupons'),
                onTap: () => _push(context, const CouponsScreen()),
              ),
              _MenuTile(
                icon: Icons.translate_rounded,
                title: L10n.instance.isAmharic ? 'ቋንቋ · አማርኛ' : 'Language · English',
                onTap: () => L10n.instance.toggle(context),
              ),
              _MenuTile(
                icon: Icons.settings_rounded,
                title: tr('Settings'),
                onTap: () => _push(context, const SettingsScreen()),
              ),
              _MenuTile(
                icon: Icons.support_agent_rounded,
                title: tr('Support'),
                onTap: () => _push(context, const SupportScreen()),
              ),
            ],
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          children[i],
        ],
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEEEEEE)),
            boxShadow: const [
              BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF06C167), Color(0xFF05944F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x3305944F),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 26,
                  weight: 800,
                  fill: 1,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(tr(title),
                  style: AppText.style(
                    color: const Color(0xFF1A1A1A),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                weight: 800,
                color: Color(0xFF06C167),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
