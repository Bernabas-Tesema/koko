import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../providers/app_providers.dart';
import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../auth/login_screen.dart';
import '../profile/support_screen.dart';
import 'driver_deliveries_screen.dart';
import 'driver_edit_profile_screen.dart';
import 'driver_notifications_screen.dart';
import 'driver_registration_extra.dart';

class DriverProfileScreen extends StatelessWidget {
  const DriverProfileScreen({super.key});

  static const Color _brand = DriverUi.brand;
  static const Color _textPrimary = DriverUi.ink;
  static const Color _textSecondary = DriverUi.muted;
  static const Color _background = DriverUi.page;

  @override
  Widget build(BuildContext context) {
    final driver = context.watch<DriverProvider>();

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
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      child: Text(
                        driver.driverName
                            .split(' ')
                            .map((p) => p.isNotEmpty ? p[0] : '')
                            .take(2)
                            .join(),
                        style: AppText.style(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driver.driverName,
                            style: AppText.style(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            driver.driverPhone,
                            style: AppText.style(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: driver.isOnline
                                  ? const Color(0xFF22C55E)
                                  : Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              driver.isOnline ? 'Online · ${driver.verificationStatus}' : 'Offline',
                              style: AppText.style(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _HeroStat(driver.rating.toStringAsFixed(1), 'Rating'),
                      _HeroStat('${driver.totalDeliveries}', 'Trips'),
                      _HeroStat('${(driver.acceptanceRate * 100).round()}%', 'Accept'),
                      _HeroStat('${(driver.completionRate * 100).round()}%', 'Complete'),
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
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.two_wheeler_rounded,
                  label: tr('Vehicle'),
                  value: driver.vehicleType,
                ),
                const Divider(height: 22, color: Color(0xFFE8E8E8)),
                _InfoRow(
                  icon: Icons.pin_outlined,
                  label: tr('Plate'),
                  value: driver.plateNumber,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Documents'),
                  style: AppText.style(
                    color: _textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                _DocChip(label: tr('License Approved')),
                const SizedBox(height: 8),
                _DocChip(label: tr('ID Approved')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SwitchListTile(
              value: driver.availableForJobs,
              activeThumbColor: _brand,
              title: Text(
                tr('Availability'),
                style: AppText.style(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                driver.availableForJobs
                    ? tr('Accepting new jobs when online') : tr('Temporarily unavailable'),
                style: AppText.style(
                  color: _textSecondary,
                  fontSize: 12,
                ),
              ),
              onChanged: driver.setAvailability,
            ),
          ),
          const SizedBox(height: 18),
          _MenuSection(
            children: [
              _MenuTile(
                icon: Icons.person_outline_rounded,
                title: tr('Edit profile'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DriverEditProfileScreen(),
                    ),
                  );
                },
              ),
              _MenuTile(
                icon: Icons.local_shipping_outlined,
                title: tr('Delivery history'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DriverDeliveriesScreen(),
                    ),
                  );
                },
              ),
              _MenuTile(
                icon: Icons.two_wheeler_outlined,
                title: tr('Vehicle details'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DriverRegistrationExtra(),
                    ),
                  );
                },
              ),
              _MenuTile(
                icon: Icons.notifications_outlined,
                title: tr('Notifications'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DriverNotificationsScreen(),
                    ),
                  );
                },
              ),
              _MenuTile(
                icon: Icons.support_agent_outlined,
                title: tr('Support'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SupportScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () {
              context.read<AuthProvider>().logout();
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

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppText.style(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 2),
          Text(tr(label),
            style: AppText.style(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF06C167).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF06C167), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(tr(label),
            style: AppText.style(
              color: const Color(0xFF666666),
              fontSize: 13,
            ),
          ),
        ),
        Text(
          value,
          style: AppText.style(
            color: const Color(0xFF222222),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _DocChip extends StatelessWidget {
  const _DocChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_rounded, color: Color(0xFF22C55E), size: 18),
          const SizedBox(width: 8),
          Text(tr(label),
            style: AppText.style(
              color: const Color(0xFF15803D),
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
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
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
