import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import 'order_success_screen.dart';

enum PaymentMethod { telebirr, cbeBirr, cashOnDelivery }

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _background = Color(0xFFF8F8F8);
  static const Color _border = Color(0xFFE8E8E8);

  PaymentMethod _payment = PaymentMethod.telebirr;
  final _noteController = TextEditingController();
  final _addressController = TextEditingController(
    text: 'Secha, near Arba Minch University',
  );
  bool _loading = false;

  @override
  void dispose() {
    _noteController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = context.read<CartProvider>();
    if (cart.items.isEmpty) return;
    final restaurantIds = cart.items.map((item) => item.food.restaurantId).toSet();
    if (restaurantIds.length > 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order from one restaurant at a time')),
      );
      return;
    }
    final restaurant = MockData.restaurantById(restaurantIds.first);
    final auth = context.read<AuthProvider>();
    final business = context.read<BusinessProvider>();
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final payment = switch (_payment) {
      PaymentMethod.telebirr => 'Telebirr',
      PaymentMethod.cbeBirr => 'CBE Birr',
      PaymentMethod.cashOnDelivery => 'Cash',
    };
    final error = business.receiveCustomerOrder(
      customerName: auth.fullName,
      customerPhone: auth.phone,
      address: _addressController.text,
      items: cart.items,
      paymentMethod: payment,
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
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final total = cart.total;
    final orderId = business.lastCustomerOrderId;
    final restaurantName = restaurant?.name ?? business.restaurantName;
    cart.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderSuccessScreen(
          total: total,
          orderId: orderId,
          restaurantName: restaurantName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _textPrimary,
        ),
        title: Text(
          'Checkout',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              physics: const BouncingScrollPhysics(),
              children: [
                _SectionCard(
                  title: 'Delivery Address',
                  child: TextField(
                    controller: _addressController,
                    maxLines: 2,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        color: _orange,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF3F3F3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Payment Method',
                  child: Column(
                    children: [
                      _PaymentTile(
                        title: 'Telebirr',
                        subtitle: 'Pay with Telebirr wallet',
                        icon: Icons.phone_android_rounded,
                        selected: _payment == PaymentMethod.telebirr,
                        onTap: () => setState(
                          () => _payment = PaymentMethod.telebirr,
                        ),
                      ),
                      const Divider(height: 1, color: _border),
                      _PaymentTile(
                        title: 'CBE Birr',
                        subtitle: 'Commercial Bank of Ethiopia',
                        icon: Icons.account_balance_rounded,
                        selected: _payment == PaymentMethod.cbeBirr,
                        onTap: () =>
                            setState(() => _payment = PaymentMethod.cbeBirr),
                      ),
                      const Divider(height: 1, color: _border),
                      _PaymentTile(
                        title: 'Cash on Delivery',
                        subtitle: 'Pay when your order arrives',
                        icon: Icons.payments_outlined,
                        selected: _payment == PaymentMethod.cashOnDelivery,
                        onTap: () => setState(
                          () => _payment = PaymentMethod.cashOnDelivery,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Delivery Note',
                  child: TextField(
                    controller: _noteController,
                    maxLines: 3,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. Call when you arrive at the gate',
                      hintStyle: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF9E9E9E),
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF3F3F3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: 'Order Summary',
                  child: Column(
                    children: [
                      _CheckoutRow(
                        label: 'Subtotal',
                        value: 'ETB ${cart.subtotal.toInt()}',
                      ),
                      const SizedBox(height: 10),
                      _CheckoutRow(
                        label: 'Delivery Fee',
                        value: 'ETB ${cart.deliveryFee.toInt()}',
                      ),
                      const SizedBox(height: 10),
                      _CheckoutRow(
                        label: 'Service Fee',
                        value: 'ETB ${cart.serviceFee.toInt()}',
                      ),
                      if (cart.discount > 0) ...[
                        const SizedBox(height: 10),
                        _CheckoutRow(
                          label: 'Discount',
                          value: '- ETB ${cart.discount.toInt()}',
                          valueColor: _orange,
                        ),
                      ],
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: _border),
                      ),
                      _CheckoutRow(
                        label: 'Total',
                        value: 'ETB ${cart.total.toInt()}',
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _orange.withValues(alpha: 0.65),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Place Order',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  static const Color _textPrimary = Color(0xFF222222);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: _textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _orange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _orange, size: 22),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          color: _textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.plusJakartaSans(
          color: _textSecondary,
          fontSize: 12,
        ),
      ),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected ? _orange : const Color(0xFFBDBDBD),
      ),
    );
  }
}

class _CheckoutRow extends StatelessWidget {
  const _CheckoutRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: bold ? _textPrimary : _textSecondary,
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            color: valueColor ?? _textPrimary,
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
