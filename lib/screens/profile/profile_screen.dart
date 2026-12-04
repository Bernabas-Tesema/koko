import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = MockData.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('Profile')),
        backgroundColor: AppColors.background,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          SoftCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                NetworkFoodImage(
                  url: user.avatarUrl,
                  width: 72,
                  height: 72,
                  borderRadius: BorderRadius.circular(36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.address,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SoftCard(
            child: Column(
              children: [
                _ProfileTile(
                  icon: Icons.person_outline,
                  title: tr('My Profile'),
                  onTap: () {},
                ),
                _ProfileTile(
                  icon: Icons.receipt_long_outlined,
                  title: tr('My Orders'),
                  onTap: () => context.push('/cart'),
                ),
                _ProfileTile(
                  icon: Icons.location_on_outlined,
                  title: tr('Delivery Address'),
                  onTap: () {},
                ),
                _ProfileTile(
                  icon: Icons.payment_outlined,
                  title: tr('Payment Methods'),
                  onTap: () {},
                ),
                _ProfileTile(
                  icon: Icons.notifications_none_rounded,
                  title: tr('Notifications'),
                  onTap: () {},
                ),
                _ProfileTile(
                  icon: Icons.help_outline,
                  title: tr('Help & Support'),
                  onTap: () {},
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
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
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              tr('Log out'),
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          title: Text(tr(title),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textHint,
          ),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 72, color: AppColors.border),
      ],
    );
  }
}
