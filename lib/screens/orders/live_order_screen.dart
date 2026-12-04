import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/phone_launch.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/koko_ui.dart';
import '../../widgets/live_track_map.dart';

/// Real-time view of an API order: payment, order number, delivery PIN,
/// progress, courier and map. Polls the server and re-verifies Chapa payments
/// when the customer returns from the hosted checkout.
class LiveOrderScreen extends StatefulWidget {
  const LiveOrderScreen({super.key, required this.orderId, this.initial, this.justPlaced = false});

  final String orderId;
  final Map<String, dynamic>? initial;
  final bool justPlaced;

  @override
  State<LiveOrderScreen> createState() => _LiveOrderScreenState();
}

class _LiveOrderScreenState extends State<LiveOrderScreen> with WidgetsBindingObserver {
  final _repo = CustomerRepository();
  Map<String, dynamic>? _order;
  Timer? _timer;
  bool _busy = false;
  String? _error;

  static const _terminal = {'delivered', 'cancelled', 'rejected'};

  String get _status => '${_order?['status'] ?? 'pending'}';
  Map get _payment => (_order?['payment'] as Map?) ?? const {};
  bool get _awaitingPayment => _status == 'awaiting_payment';

  @override
  void initState() {
    super.initState();
    _order = widget.initial;
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the Chapa page: ask the server to verify with Chapa right away.
    if (state == AppLifecycleState.resumed && _awaitingPayment) _verify(silent: true);
  }

  Future<void> _refresh() async {
    try {
      final o = await _repo.order(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = o;
        _error = null;
      });
      if (_terminal.contains(o['status'])) _timer?.cancel();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && _order == null) setState(() => _error = tr('Could not reach KOKO. Check your connection.'));
    }
  }

  Future<void> _verify({bool silent = false}) async {
    setState(() => _busy = true);
    try {
      final res = await _repo.verifyPayment(widget.orderId);
      await _refresh();
      if (!silent && mounted && res['status'] != 'paid') {
        _snack(tr('Payment not received yet. Finish paying on the Chapa page.'));
      }
    } on ApiException catch (e) {
      if (!silent) _snack(e.message);
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      var url = '${_payment['checkout_url'] ?? ''}';
      if (url.isEmpty || _payment['status'] == 'failed') {
        final res = await _repo.retryPayment(widget.orderId);
        url = '${res['checkout_url'] ?? ''}';
      }
      if (url.isNotEmpty) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        _snack(tr('Payment page is not available. Try again.'));
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _cancel() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) {
        final reasons = [
          tr('Ordered by mistake'),
          tr('Taking too long'),
          tr('Want to change my order'),
          tr('Other'),
        ];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(tr('Why are you cancelling?'), style: KText.h2()),
              ),
              for (final r in reasons)
                ListTile(title: Text(r), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.pop(ctx, r)),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (reason == null) return;
    setState(() => _busy = true);
    try {
      await _repo.cancel(widget.orderId, reason: reason);
      await _refresh();
      if (_payment['status'] == 'refunded' || _payment['status'] == 'paid') {
        _snack(tr('Order cancelled. Your refund is on its way.'));
      } else {
        _snack(tr('Order cancelled.'));
      }
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
  }

  void _snack(String m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  /// 0 placed · 1 preparing · 2 on the way · 3 delivered
  int get _stage {
    switch (_status) {
      case 'accepted':
      case 'preparing':
      case 'ready':
      case 'driver_assigned':
      case 'driver_accepted':
      case 'arrived_at_restaurant':
        return 1;
      case 'picked_up':
      case 'on_the_way':
      case 'arrived_at_customer':
        return 2;
      case 'delivered':
        return 3;
      default:
        return 0;
    }
  }

  String get _headline {
    switch (_status) {
      case 'awaiting_payment':
        return tr('Complete your payment');
      case 'pending':
        return tr('Waiting for the restaurant to accept');
      case 'accepted':
      case 'preparing':
        return tr('Preparing your order');
      case 'ready':
      case 'driver_assigned':
      case 'driver_accepted':
      case 'arrived_at_restaurant':
        return tr('Your courier is heading to the restaurant');
      case 'picked_up':
      case 'on_the_way':
        return tr('Your order is on the way');
      case 'arrived_at_customer':
        return tr('Your courier has arrived');
      case 'delivered':
        return tr('Enjoy your meal!');
      case 'cancelled':
        return tr('Order cancelled');
      case 'rejected':
        return tr('The restaurant could not take this order');
      default:
        return statusLabel(_status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = _order;
    if (o == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center, style: KText.body()),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _refresh, child: Text(tr('Retry'))),
                    ],
                  ),
                ),
        ),
      );
    }

    final restaurantLat = double.tryParse('${o['restaurant_latitude'] ?? ''}');
    final restaurantLng = double.tryParse('${o['restaurant_longitude'] ?? ''}');
    final dropLat = double.tryParse('${o['delivery_latitude'] ?? ''}');
    final dropLng = double.tryParse('${o['delivery_longitude'] ?? ''}');
    final driverLoc = o['driver_location'] as Map?;
    final hasMap = restaurantLat != null && restaurantLng != null && dropLat != null && dropLng != null;
    final cancelled = _status == 'cancelled' || _status == 'rejected';
    final items = (o['items'] as List?) ?? const [];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('${o['order_number'] ?? ''}'),
        actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            if (widget.justPlaced && !_awaitingPayment && !cancelled)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.primaryDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('Order confirmed! We sent your order number and PIN by SMS.'),
                        style: KText.body(AppColors.primaryDark),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(_headline, style: KText.h1()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('${o['restaurant_name'] ?? ''}', style: KText.muted(15)),
            ),
            if (!cancelled && !_awaitingPayment)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: _Progress(stage: _stage),
              ),
            if (_awaitingPayment) _paymentCard(o),
            if (cancelled) _cancelledCard(o),
            if (hasMap && !cancelled && _stage >= 1 && _stage < 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: LiveTrackMap(
                    height: 220,
                    restaurant: LatLng(restaurantLat, restaurantLng),
                    customer: LatLng(dropLat, dropLng),
                    driver: driverLoc == null
                        ? null
                        : LatLng((driverLoc['lat'] as num).toDouble(), (driverLoc['lng'] as num).toDouble()),
                    pulseDriver: true,
                  ),
                ),
              ),
            if (!_awaitingPayment && !cancelled) _pinCard(o),
            if (o['driver_name'] != null && !cancelled) _courierCard(o),
            const SizedBox(height: 8),
            const KDivider(thick: true),
            KSectionTitle(tr('Order details'), padding: const EdgeInsets.fromLTRB(16, 16, 16, 6)),
            KTile(
              icon: Icons.tag_rounded,
              title: '${o['order_number']}',
              subtitle: tr('Order number'),
              trailing: IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${o['order_number']}'));
                  _snack(tr('Copied'));
                },
              ),
            ),
            KTile(
              icon: Icons.location_on_outlined,
              title: '${o['delivery_address'] ?? ''}',
              subtitle: tr('Delivery address'),
            ),
            KTile(
              icon: _payment['method'] == 'cod' ? Icons.payments_outlined : Icons.account_balance_wallet_outlined,
              title: _payment['method'] == 'cod' ? tr('Cash on delivery') : tr('Paid online with Chapa'),
              subtitle: _payStatus('${_payment['status'] ?? ''}'),
            ),
            const SizedBox(height: 4),
            for (final it in items.cast<Map>())
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: Row(
                  children: [
                    Text('${it['quantity']}×', style: KText.label()),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${it['food_name']}', style: KText.body())),
                    Text(money(double.tryParse('${it['line_total']}') ?? 0), style: KText.body()),
                  ],
                ),
              ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(tr('Total'), style: KText.title())),
                  Text(money(double.tryParse('${o['total_amount']}') ?? 0), style: KText.title()),
                ],
              ),
            ),
            if (o['can_cancel'] == true)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: OutlinedButton(
                  onPressed: _busy ? null : _cancel,
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                  child: Text(tr('Cancel order')),
                ),
              ),
            if (o['restaurant_phone'] != null && !cancelled)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: OutlinedButton.icon(
                  onPressed: () => openPhoneCall('${o['restaurant_phone']}'),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(tr('Call restaurant')),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _payStatus(String s) => switch (s) {
        'paid' => tr('Paid'),
        'pending' => tr('Payment pending'),
        'failed' => tr('Payment failed'),
        'refunded' => tr('Refunded'),
        'cancelled' => tr('Not charged'),
        _ => s,
      };

  Widget _paymentCard(Map o) {
    final minutes = o['payment_timeout_minutes'] ?? 15;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_clock_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('The restaurant starts cooking once payment is confirmed.'),
                  style: KText.body(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr('Unpaid orders are cancelled automatically after {m} minutes.', {'m': minutes}),
            style: KText.muted(12),
          ),
          if ('${_payment['failure_reason'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('${_payment['failure_reason']}', style: KText.muted(12)),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _pay,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(tr('Pay {amount} with Chapa', {'amount': money(double.tryParse('${o['total_amount']}') ?? 0)})),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _busy ? null : () => _verify(),
              child: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(tr("I've paid — check status")),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cancelledCard(Map o) {
    final refunded = _payment['status'] == 'refunded';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFFE9E5), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ('${o['cancellation_reason'] ?? ''}'.isNotEmpty) Text('${o['cancellation_reason']}', style: KText.body()),
          if (refunded) ...[
            const SizedBox(height: 6),
            Text(
              tr('Refund of {amount} sent to your Chapa payment method.',
                  {'amount': money(double.tryParse('${_payment['refund_amount'] ?? o['total_amount']}') ?? 0)}),
              style: KText.body(AppColors.primaryDark),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pinCard(Map o) {
    final pin = '${o['delivery_pin'] ?? ''}';
    if (pin.isEmpty || _status == 'delivered') return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Delivery PIN'), style: AppText.style(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  tr('Share it with your courier only at hand-off.'),
                  style: AppText.style(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Row(
            children: [
              for (final ch in pin.split(''))
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  width: 34,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(8)),
                  child: Text(ch, style: AppText.style(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _courierCard(Map o) {
    final vehicle = o['driver_vehicle'] as Map?;
    final rating = (vehicle?['rating'] as num?)?.toDouble() ?? 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.inputFill,
            child: Text(
              '${o['driver_name']}'.isEmpty ? '?' : '${o['driver_name']}'[0],
              style: KText.h2(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${o['driver_name']}', style: KText.title()),
                const SizedBox(height: 2),
                Text(
                  [
                    tr('Your courier'),
                    if ('${vehicle?['plate'] ?? ''}'.isNotEmpty) '${vehicle?['plate']}',
                    if (rating > 0) '★ ${rating.toStringAsFixed(1)}',
                  ].join(' · '),
                  style: KText.muted(12),
                ),
              ],
            ),
          ),
          if (o['driver_phone'] != null) ...[
            _RoundIcon(icon: Icons.chat_bubble_outline_rounded, onTap: () => openPhoneSms('${o['driver_phone']}')),
            const SizedBox(width: 8),
            _RoundIcon(icon: Icons.call_rounded, onTap: () => openPhoneCall('${o['driver_phone']}'), dark: true),
          ],
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap, this.dark = false});

  final IconData icon;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark ? AppColors.ink : AppColors.inputFill,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Icon(icon, size: 20, color: dark ? Colors.white : AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.stage});

  final int stage;

  @override
  Widget build(BuildContext context) {
    final labels = [tr('Placed'), tr('Preparing'), tr('On the way'), tr('Delivered')];
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: i == stage && stage < 3
                      ? const LinearProgressIndicator(
                          minHeight: 5,
                          color: AppColors.primary,
                          backgroundColor: AppColors.primarySoft,
                        )
                      : Container(height: 5, color: i <= stage ? AppColors.primary : AppColors.border),
                ),
              ),
              if (i < 3) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Text(
                  labels[i],
                  textAlign: i == 0 ? TextAlign.start : (i == 3 ? TextAlign.end : TextAlign.center),
                  style: AppText.style(
                    fontSize: 12,
                    fontWeight: i == stage ? FontWeight.w800 : FontWeight.w500,
                    color: i <= stage ? AppColors.textPrimary : AppColors.textHint,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
