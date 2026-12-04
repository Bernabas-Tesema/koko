import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import '../auth/login_screen.dart';
import 'business_shell.dart';

class BusinessPendingScreen extends StatelessWidget {
  const BusinessPendingScreen({super.key});

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final business = context.watch<BusinessProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: Column(
            children: [
              Text(
                tr('KOKO Delivery'),
                style: AppText.style(
                  color: _brand,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: _brand.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.hourglass_top_rounded, size: 44, color: _brand),
              ),
              const SizedBox(height: 24),
              Text(
                business.approvalStatus == ApprovalStatus.rejected
                    ? tr('Registration rejected') : tr('Waiting for admin approval'),
                textAlign: TextAlign.center,
                style: AppText.style(
                  color: _textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                business.approvalStatus == ApprovalStatus.rejected
                    ? 'Your restaurant registration was rejected. Contact KOKO support or update your documents and try again.'
                    : 'Thanks for registering ${business.restaurantName}. A KOKO admin must approve your restaurant before you can manage menu, orders, and payouts.',
                textAlign: TextAlign.center,
                style: AppText.style(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8E8E8)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoRow(label: tr('Restaurant'), value: business.restaurantName),
                    _InfoRow(label: tr('Owner'), value: business.ownerName.isEmpty ? auth.fullName : business.ownerName),
                    _InfoRow(label: tr('Phone'), value: business.phone.isEmpty ? auth.phone : business.phone),
                    _InfoRow(label: 'TIN', value: business.tinNumber.isEmpty ? '—' : business.tinNumber),
                    _InfoRow(label: tr('Status'), value: business.approvalStatus.name.toUpperCase()),
                    if (business.uploadedDocuments.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        tr('Submitted documents'),
                        style: AppText.style(
                          color: const Color(0xFF666666),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final doc in business.uploadedDocuments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.description_outlined, size: 16, color: Color(0xFF06C167)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  doc,
                                  style: AppText.style(
                                    color: const Color(0xFF222222),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    business.syncApprovalForPhone(auth.phone);
                    if (business.approvalStatus == ApprovalStatus.approved) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(builder: (_) => const BusinessShell()),
                        (_) => false,
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            tr('Still pending admin approval'),
                            style: AppText.style(),
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    tr('Check approval status'),
                    style: AppText.style(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    // Demo / ops: simulate Django admin approve
                    business.approveByAdmin(auth.phone);
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(builder: (_) => const BusinessShell()),
                      (_) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textPrimary,
                    side: const BorderSide(color: Color(0xFFE8E8E8)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    tr('Demo: Approve as admin'),
                    style: AppText.style(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  context.read<AuthProvider>().logout();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                },
                child: Text(
                  tr('Back to home'),
                  style: AppText.style(
                    color: _brand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(tr(label),
              style: AppText.style(
                color: const Color(0xFF666666),
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppText.style(
                color: const Color(0xFF222222),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
