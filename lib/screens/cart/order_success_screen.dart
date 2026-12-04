import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:lottie/lottie.dart';

import '../../core/navigation/app_transitions.dart';
import '../shell/main_nav_shell.dart';
import '../tracking/tracking_screen.dart';

class OrderSuccessScreen extends StatefulWidget {
  const OrderSuccessScreen({
    super.key,
    this.total = 0,
    this.orderId,
    this.restaurantName = 'Secha Kitchen',
  });

  final double total;
  final String? orderId;
  final String restaurantName;

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            children: [
              const Spacer(flex: 2),
              FadeTransition(
                opacity: _fade,
                child: SizedBox(
                  width: 240,
                  height: 240,
                  child: Lottie.network(
                    'https://assets10.lottiefiles.com/packages/lf20_jbrw3hcz.json',
                    repeat: false,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                tr('Order Successfully Placed'),
                textAlign: TextAlign.center,
                style: AppText.style(
                  color: _textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${widget.restaurantName} has the order. They accept it, cook it, then a driver brings it to you.',
                textAlign: TextAlign.center,
                style: AppText.style(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F8EF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _brand.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_rounded, color: _brand),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Estimated delivery'),
                            style: AppText.style(
                              color: _textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr('30 minutes'),
                            style: AppText.style(
                              color: _textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.total > 0)
                      Text(
                        'ETB ${widget.total.toInt()}',
                        style: AppText.style(
                          color: _brand,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => context.pushFadeSlide(
                    TrackingScreen(
                      orderId: widget.orderId,
                      restaurantName: widget.restaurantName,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    tr('Track delivery'),
                    style: AppText.style(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      AppTransitions.fadeSlide(const MainNavShell()),
                      (route) => false,
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textPrimary,
                    side: const BorderSide(color: Color(0xFFE8E8E8)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    tr('Back Home'),
                    style: AppText.style(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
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
