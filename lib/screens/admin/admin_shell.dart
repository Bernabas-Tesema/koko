import 'package:flutter/material.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../providers/app_providers.dart';
import '../auth/login_screen.dart';

/// Lightweight admin home after shared login detects admin role.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F6F6),
        elevation: 0,
        title: Text(
          'Admin Dashboard',
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              context.read<AuthProvider>().logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: Text(
              'Logout',
              style: AppText.style(
                color: _brand,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            'Welcome, ${auth.fullName}',
            style: AppText.style(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create restaurant and delivery accounts from Django admin. Users verify OTP on the phone you register, then set a password and use the shared login.',
            style: AppText.style(
              color: _textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          _tile(Icons.storefront_outlined, 'Restaurants', 'Approve businesses & menus'),
          _tile(Icons.delivery_dining_rounded, 'Drivers', 'Issue delivery credentials'),
          _tile(Icons.people_outline_rounded, 'Customers', 'Support & account status'),
          _tile(Icons.sms_outlined, 'OTP / SMS', 'Codes sent via backend SMS provider'),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.style(
                    fontWeight: FontWeight.w800,
                    color: _textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppText.style(
                    color: _textSecondary,
                    fontSize: 12,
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
