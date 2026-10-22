import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/business_provider.dart';

class BusinessAnalyticsScreen extends StatefulWidget {
  const BusinessAnalyticsScreen({super.key, this.embedded = false});

  /// When true, used as a bottom-nav tab (no back button, extra bottom padding).
  final bool embedded;

  @override
  State<BusinessAnalyticsScreen> createState() => _BusinessAnalyticsScreenState();
}

class _BusinessAnalyticsScreenState extends State<BusinessAnalyticsScreen> {
  int _period = 0; // 0 today, 1 week, 2 month

  Duration get _lookback {
    switch (_period) {
      case 1:
        return const Duration(days: 7);
      case 2:
        return const Duration(days: 30);
      default:
        return const Duration(days: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final s = biz.salesSummary(lookback: _lookback);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        automaticallyImplyLeading: !widget.embedded,
        leading: widget.embedded
            ? null
            : IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                color: AppColors.textPrimary,
              ),
        title: Text(
          'Sales & Reports',
          style: GoogleFonts.plusJakartaSans(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, widget.embedded ? 110 : 28),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _chip('Today', 0),
                _chip('Weekly', 1),
                _chip('Monthly', 2),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _moneyCard('Gross sales (food)', s.grossSales),
          _moneyCard('Discounts', -s.discounts),
          _moneyCard('Refunds / cancelled', -s.refunds),
          _moneyCard('Delivery fees (not restaurant)', s.deliveryFees, muted: true),
          _moneyCard('Platform commission', -s.platformCommission),
          _moneyCard('Net restaurant earnings', s.netEarnings, emphasize: true),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _stat('Orders', '${s.orderCount}')),
              const SizedBox(width: 8),
              Expanded(child: _stat('Completed', '${s.completedCount}')),
              const SizedBox(width: 8),
              Expanded(child: _stat('Cancelled', '${s.cancelledCount}')),
            ],
          ),
          const SizedBox(height: 8),
          _stat('Avg order value', 'ETB ${s.avgOrderValue.toStringAsFixed(0)}'),
          const SizedBox(height: 18),
          Text(
            'Best-selling foods',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (s.topFoods.isEmpty)
            Text(
              'No completed sales in this period.',
              style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
            )
          else
            ...s.topFoods.map((e) {
              final max = s.topFoods.first.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${e.value} sold',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: max == 0 ? 0 : e.value / max,
                        minHeight: 8,
                        backgroundColor: AppColors.border,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 16),
          Text(
            'By payment method',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (s.byPaymentMethod.isEmpty)
            Text(
              'No payment data yet.',
              style: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
            )
          else
            ...s.byPaymentMethod.entries.map(
              (e) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e.key, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                trailing: Text(
                  'ETB ${e.value.toStringAsFixed(0)}',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'Figures are calculated from order records (subtotal − discounts − commission). '
            'Delivery fees are excluded from restaurant earnings.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, int value) {
    final selected = _period == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _period = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _moneyCard(String label, double amount, {bool emphasize = false, bool muted = false}) {
    final negative = amount < 0;
    final display = amount.abs();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: emphasize ? AppColors.primary.withValues(alpha: 0.1) : Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color: muted ? AppColors.textSecondary : AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            '${negative ? '− ' : ''}ETB ${display.toStringAsFixed(0)}',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800,
              color: emphasize
                  ? AppColors.primary
                  : (negative ? AppColors.error : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
