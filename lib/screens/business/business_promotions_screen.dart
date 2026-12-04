import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../providers/business_provider.dart';

class BusinessPromotionsScreen extends StatelessWidget {
  const BusinessPromotionsScreen({super.key});

  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    final business = context.watch<BusinessProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F6F6),
        elevation: 0,
        title: Text(
          tr('Promotions'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _showAddPromo(context),
            icon: const Icon(Icons.add_rounded, color: _brand),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            tr('Create offers customers see in the app — discounts, free delivery, and lunch deals.'),
            style: AppText.style(color: _textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),
          ...business.promotions.map((promo) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          promo.title,
                          style: AppText.style(
                            fontWeight: FontWeight.w800,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${promo.code} · ${promo.discountLabel}',
                          style: AppText.style(
                            color: _textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: promo.active,
                    activeTrackColor: const Color(0xFF22C55E),
                    onChanged: (_) =>
                        context.read<BusinessProvider>().togglePromotion(promo.id),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _showAddPromo(BuildContext context) async {
    final title = TextEditingController();
    final code = TextEditingController();
    final discount = TextEditingController(text: tr('10% off'));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('New promotion'), style: AppText.style(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: InputDecoration(labelText: tr('Title')),
            ),
            TextField(
              controller: code,
              decoration: InputDecoration(labelText: tr('Code')),
            ),
            TextField(
              controller: discount,
              decoration: InputDecoration(labelText: tr('Discount label')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Create'))),
        ],
      ),
    );
    if (ok == true && context.mounted && title.text.trim().isNotEmpty && code.text.trim().isNotEmpty) {
      context.read<BusinessProvider>().addPromotion(
            title: title.text.trim(),
            code: code.text.trim(),
            discountLabel: discount.text.trim().isEmpty ? 'Special offer' : discount.text.trim(),
          );
    }
  }
}
