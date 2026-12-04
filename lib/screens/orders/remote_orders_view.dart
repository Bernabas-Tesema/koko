import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/koko_ui.dart';
import '../cart/cart_screen.dart';
import 'live_order_screen.dart';

/// Orders tab backed by the API: active orders on top, then past orders with reorder.
class RemoteOrdersView extends StatefulWidget {
  const RemoteOrdersView({super.key});

  @override
  State<RemoteOrdersView> createState() => _RemoteOrdersViewState();
}

class _RemoteOrdersViewState extends State<RemoteOrdersView> {
  final _repo = CustomerRepository();
  List<Map<String, dynamic>>? _orders;
  String? _error;

  static const _done = {'delivered', 'cancelled', 'rejected'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await _repo.orders();
      if (mounted) setState(() => (_orders = list, _error = null));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = tr('Could not reach KOKO. Check your connection.'));
    }
  }

  Future<void> _reorder(Map<String, dynamic> o) async {
    // Rebuild the local cart from the order lines so prices stay current.
    try {
      final full = await _repo.order('${o['id']}');
      if (!mounted) return;
      final cart = context.read<CartProvider>()..clear();
      var missing = 0;
      for (final it in ((full['items'] as List?) ?? const []).cast<Map>()) {
        final food = MockData.foodById('${it['food']}');
        if (food == null || !food.isAvailable) {
          missing++;
          continue;
        }
        final extras = ((it['customizations'] as Map?)?['extras'] as List?)?.map((e) => '$e').toList() ?? const <String>[];
        cart.addItem(food, quantity: (it['quantity'] as num).toInt(), addonIds: extras);
      }
      if (missing > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('{n} item(s) are no longer available.', {'n': missing}))),
        );
      }
      if (cart.items.isNotEmpty) context.pushFadeSlide(const CartScreen());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final orders = _orders;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: false,
        title: Text(tr('Orders'), style: KText.h1()),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: orders == null
            ? ListView(
                children: [
                  const SizedBox(height: 160),
                  Center(
                    child: _error == null
                        ? const CircularProgressIndicator()
                        : Column(
                            children: [
                              Text(_error!, style: KText.body()),
                              TextButton(onPressed: _load, child: Text(tr('Retry'))),
                            ],
                          ),
                  ),
                ],
              )
            : orders.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 140),
                      const Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.textHint),
                      const SizedBox(height: 12),
                      Center(child: Text(tr('No orders yet'), style: KText.h2())),
                      const SizedBox(height: 6),
                      Center(child: Text(tr('Your orders will show up here.'), style: KText.muted())),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      if (orders.any((o) => !_done.contains(o['status']))) ...[
                        KSectionTitle(tr('In progress'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 8)),
                        for (final o in orders.where((o) => !_done.contains(o['status']))) _card(o, active: true),
                      ],
                      if (orders.any((o) => _done.contains(o['status']))) ...[
                        KSectionTitle(tr('Past orders'), padding: const EdgeInsets.fromLTRB(16, 20, 16, 8)),
                        for (final o in orders.where((o) => _done.contains(o['status']))) _card(o),
                      ],
                    ],
                  ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> o, {bool active = false}) {
    final status = '${o['status']}';
    final created = DateTime.tryParse('${o['created_at']}')?.toLocal();
    return InkWell(
      onTap: () async {
        await context.pushFadeSlide(LiveOrderScreen(orderId: '${o['id']}'));
        _load();
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: active ? AppColors.canvas : Colors.white,
          border: Border.all(color: active ? Colors.transparent : AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.storefront_rounded),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${o['restaurant_name'] ?? ''}', style: KText.title(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    [
                      '${o['order_number'] ?? ''}',
                      money(double.tryParse('${o['total_amount']}') ?? 0),
                      if (created != null) '${created.day}/${created.month} ${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}',
                    ].join(' · '),
                    style: KText.muted(12),
                  ),
                  const SizedBox(height: 6),
                  KBadge(statusLabel(status), tone: toneForStatus(status)),
                ],
              ),
            ),
            if (!active && status == 'delivered')
              TextButton(onPressed: () => _reorder(o), child: Text(tr('Reorder')))
            else
              const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
