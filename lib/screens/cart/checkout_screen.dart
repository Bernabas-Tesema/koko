import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/koko_ui.dart';
import '../orders/live_order_screen.dart';
import 'order_success_screen.dart';

/// Chapa covers telebirr, CBE Birr, M-Pesa, Amole and cards on one hosted page.
enum PaymentMethod { chapa, cashOnDelivery }

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _repo = CustomerRepository();
  final _noteController = TextEditingController();
  final _addressController = TextEditingController();
  final _landmarkController = TextEditingController();

  PaymentMethod _payment = PaymentMethod.chapa;
  bool _placing = false;
  bool _syncing = false;
  String? _error;

  // Remote mode state
  List<Map<String, dynamic>> _addresses = [];
  String? _addressId;
  Map<String, dynamic>? _pricing;
  Position? _position;

  bool get _remote => context.read<AuthProvider>().isRemote;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    _noteController.dispose();
    _addressController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    _locate();
    if (!_remote) {
      _addressController.text = 'Secha, near Arba Minch University';
      setState(() {});
      return;
    }
    setState(() => _syncing = true);
    try {
      final cart = context.read<CartProvider>();
      final results = await Future.wait([
        _repo.addresses(),
        _repo.syncCart(cart.items, coupon: cart.promoCode),
      ]);
      _addresses = results[0] as List<Map<String, dynamic>>;
      final def = _addresses.where((a) => a['is_default'] == true).firstOrNull ?? _addresses.firstOrNull;
      _addressId = def?['id']?.toString();
      final server = results[1] as Map<String, dynamic>;
      _pricing = (server['pricing'] as Map?)?.cast<String, dynamic>();
      _error = null;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = tr('Could not reach KOKO. Check your connection.');
    }
    if (mounted) setState(() => _syncing = false);
  }

  Future<void> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)),
      );
      if (mounted) setState(() => _position = pos);
    } catch (_) {}
  }

  double _p(String key, double fallback) => double.tryParse('${_pricing?[key] ?? ''}') ?? fallback;

  Future<void> _placeOrder() async {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) return;
    if (cart.items.map((i) => i.food.restaurantId).toSet().length > 1) {
      _snack(tr('Order from one restaurant at a time'));
      return;
    }
    if (_remote) {
      await _placeRemote(cart);
    } else {
      await _placeLocal(cart);
    }
  }

  Future<void> _placeRemote(CartProvider cart) async {
    setState(() => _placing = true);
    try {
      var addressId = _addressId;
      if (addressId == null) {
        if (_addressController.text.trim().length < 3) {
          _snack(tr('Add a delivery address'));
          setState(() => _placing = false);
          return;
        }
        final created = await _repo.addAddress(
          line: _addressController.text.trim(),
          landmark: _landmarkController.text.trim(),
          lat: _position?.latitude,
          lng: _position?.longitude,
        );
        addressId = created['id']?.toString();
      }
      // Re-sync right before checkout so the server cart matches exactly.
      await _repo.syncCart(cart.items, coupon: cart.promoCode);
      final order = await _repo.checkout(
        paymentMethod: _payment == PaymentMethod.chapa ? 'chapa' : 'cod',
        addressId: addressId,
        notes: _noteController.text.trim(),
        lat: _position?.latitude,
        lng: _position?.longitude,
      );
      cart.clear();
      final checkoutUrl = order['checkout_url']?.toString();
      if (checkoutUrl != null && checkoutUrl.isNotEmpty) {
        await launchUrl(Uri.parse(checkoutUrl), mode: LaunchMode.externalApplication);
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => LiveOrderScreen(orderId: '${order['id']}', initial: order, justPlaced: true),
        ),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack(tr('Could not reach KOKO. Check your connection.'));
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  Future<void> _placeLocal(CartProvider cart) async {
    final restaurant = MockData.restaurantById(cart.items.first.food.restaurantId);
    final auth = context.read<AuthProvider>();
    final business = context.read<BusinessProvider>();
    setState(() => _placing = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final error = business.receiveCustomerOrder(
      customerName: auth.fullName,
      customerPhone: auth.phone,
      address: _addressController.text,
      items: cart.items,
      paymentMethod: _payment == PaymentMethod.chapa ? tr('Chapa') : tr('Cash'),
      subtotal: cart.subtotal,
      deliveryFee: cart.deliveryFee,
      discount: cart.discount,
      total: cart.total,
      restaurantName: restaurant?.name ?? business.restaurantName,
      pickupAddress: restaurant?.address ?? business.address,
      restaurantLat: business.latitude,
      restaurantLng: business.longitude,
      notes: _noteController.text,
    );
    setState(() => _placing = false);
    if (error != null) {
      _snack(error);
      return;
    }
    final total = cart.total;
    cart.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderSuccessScreen(
          total: total,
          orderId: business.lastCustomerOrderId,
          restaurantName: restaurant?.name ?? business.restaurantName,
        ),
      ),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(message))));
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final restaurant = cart.items.isEmpty ? null : MockData.restaurantById(cart.items.first.food.restaurantId);
    final subtotal = _p('subtotal', cart.subtotal);
    final delivery = _p('delivery_fee', cart.deliveryFee);
    final service = _p('service_fee', cart.serviceFee);
    final tax = _p('tax_amount', cart.tax);
    final discount = _p('discount_amount', cart.discount);
    final total = _p('total', _p('total_amount', cart.total));
    final minOrder = restaurant?.minOrder ?? 0;
    final belowMin = minOrder > 0 && subtotal < minOrder;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(tr('Checkout')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _syncing
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (_error != null)
                  _Banner(
                    icon: Icons.error_outline_rounded,
                    text: _error!,
                    tone: KTone.bad,
                    action: tr('Retry'),
                    onAction: _prepare,
                  ),
                // ---- Delivery details
                KSectionTitle(tr('Delivery details'), padding: const EdgeInsets.fromLTRB(16, 8, 16, 6)),
                if (_addresses.isNotEmpty)
                  ..._addresses.map(
                    (a) => RadioListTile<String?>(
                      value: '${a['id']}',
                      groupValue: _addressId,
                      onChanged: (v) => setState(() => _addressId = v),
                      activeColor: AppColors.ink,
                      title: Text('${a['address_line']}', style: KText.title()),
                      subtitle: Text(
                        [tr(_labelEn('${a['label']}')), if ('${a['landmark'] ?? ''}'.isNotEmpty) '${a['landmark']}']
                            .join(' · '),
                        style: KText.muted(),
                      ),
                      secondary: Icon(_labelIcon('${a['label']}')),
                    ),
                  ),
                if (_addresses.isNotEmpty)
                  RadioListTile<String?>(
                    value: null,
                    groupValue: _addressId,
                    onChanged: (v) => setState(() => _addressId = null),
                    activeColor: AppColors.ink,
                    title: Text(tr('Deliver somewhere else'), style: KText.title()),
                    secondary: const Icon(Icons.add_location_alt_outlined),
                  ),
                if (_addressId == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Column(
                      children: [
                        TextField(
                          controller: _addressController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.location_on_outlined),
                            hintText: tr('Street, building, area'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _landmarkController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.flag_outlined),
                            hintText: tr('Landmark (e.g. near the bank)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      Icon(
                        _position != null ? Icons.my_location_rounded : Icons.location_searching_rounded,
                        size: 16,
                        color: _position != null ? AppColors.primaryDark : AppColors.textHint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _position != null
                              ? tr('GPS pin attached so your courier finds you')
                              : tr('Turn on location for a precise drop-off pin'),
                          style: KText.muted(12),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.sticky_note_2_outlined),
                      hintText: tr('Note for the restaurant or courier'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const KDivider(thick: true),

                // ---- Payment
                KSectionTitle(tr('Payment'), padding: const EdgeInsets.fromLTRB(16, 16, 16, 6)),
                _PayOption(
                  selected: _payment == PaymentMethod.chapa,
                  onTap: () => setState(() => _payment = PaymentMethod.chapa),
                  icon: Icons.account_balance_wallet_rounded,
                  title: tr('Pay online with Chapa'),
                  subtitle: tr('telebirr · CBE Birr · M-Pesa · Amole · Card'),
                  badge: tr('Recommended'),
                ),
                _PayOption(
                  selected: _payment == PaymentMethod.cashOnDelivery,
                  onTap: () => setState(() => _payment = PaymentMethod.cashOnDelivery),
                  icon: Icons.payments_outlined,
                  title: tr('Cash on delivery'),
                  subtitle: tr('Pay the courier when your food arrives'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.sms_outlined, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tr('Your order number and delivery PIN are sent by SMS once the order is confirmed.'),
                          style: KText.muted(12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const KDivider(thick: true),

                // ---- Summary
                KSectionTitle(
                  restaurant?.name ?? tr('Order summary'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                ),
                for (final item in cart.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.inputFill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('${item.quantity}', style: KText.label()),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(item.food.name, style: KText.body())),
                        Text(money(item.lineTotal), style: KText.body()),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                _Row(tr('Subtotal'), money(subtotal)),
                _Row(tr('Delivery fee'), money(delivery)),
                if (service > 0) _Row(tr('Service fee'), money(service)),
                if (tax > 0) _Row(tr('Tax'), money(tax)),
                if (discount > 0) _Row(tr('Promotion'), '-${money(discount)}', color: AppColors.primaryDark),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider()),
                _Row(tr('Total'), money(total), bold: true),
                if (belowMin)
                  _Banner(
                    icon: Icons.info_outline_rounded,
                    tone: KTone.warn,
                    text: tr('Minimum order for this restaurant is {amount}.', {'amount': money(minOrder)}),
                  ),
              ],
            ),
      bottomNavigationBar: KBottomAction(
        label: _payment == PaymentMethod.chapa ? tr('Continue to payment') : tr('Place order'),
        trailing: money(total),
        loading: _placing,
        onPressed: cart.items.isEmpty || belowMin || _syncing ? null : _placeOrder,
      ),
    );
  }

  static String _labelEn(String label) => switch (label) {
        'work' => 'Work',
        'other' => 'Other',
        _ => 'Home',
      };

  static IconData _labelIcon(String label) => switch (label) {
        'work' => Icons.work_outline_rounded,
        'other' => Icons.place_outlined,
        _ => Icons.home_outlined,
      };
}

class _PayOption extends StatelessWidget {
  const _PayOption({
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
  });

  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.ink : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              Icon(icon, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(tr(title), style: KText.title()),
                        if (badge != null) KBadge(badge!, tone: KTone.good),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(tr(subtitle), style: KText.muted(12)),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? AppColors.ink : AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false, this.color});

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = AppText.style(
      fontSize: bold ? 17 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: color ?? (bold ? AppColors.textPrimary : AppColors.textSecondary),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Row(children: [Expanded(child: Text(tr(label), style: style)), Text(value, style: style)]),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, required this.tone, this.action, this.onAction});

  final IconData icon;
  final String text;
  final KTone tone;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final bg = tone == KTone.bad ? const Color(0xFFFFE9E5) : const Color(0xFFFFF4DB);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(tr(text), style: KText.body())),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}
