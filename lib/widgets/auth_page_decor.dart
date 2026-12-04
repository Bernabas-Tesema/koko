import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';

/// Shared warm page tone for auth / onboarding (not flat white).
class AuthColors {
  AuthColors._();

  static const Color page = Color(0xFFF6F6F6);
  static const Color brand = Color(0xFF06C167);
  static const Color accent = Color(0xFF05944F);
}

/// Soft orange corner accents for auth / onboarding screens.
class AuthPageDecor extends StatelessWidget {
  const AuthPageDecor({super.key, required this.child});

  final Widget child;

  static const Color _brand = AuthColors.brand;
  static const Color _accent = AuthColors.accent;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -70,
          right: -50,
          child: _blob(160, _brand.withValues(alpha: 0.14)),
        ),
        Positioned(
          top: 120,
          left: -60,
          child: _blob(120, _accent.withValues(alpha: 0.08)),
        ),
        Positioned(
          bottom: -40,
          right: -30,
          child: _blob(140, _brand.withValues(alpha: 0.10)),
        ),
        Positioned(
          bottom: 80,
          left: -50,
          child: _blob(90, _accent.withValues(alpha: 0.07)),
        ),
        child,
      ],
    );
  }

  Widget _blob(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

/// Blends white image backdrops into [AuthColors.page] so hero icons match the screen.
class AuthHeroImage extends StatelessWidget {
  const AuthHeroImage({
    super.key,
    required this.asset,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      color: AuthColors.page,
      colorBlendMode: BlendMode.multiply,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: AuthColors.brand.withValues(alpha: 0.2),
        child: SizedBox(width: width, height: height),
      ),
    );
  }
}

class KokoBrandTitle extends StatelessWidget {
  const KokoBrandTitle({
    super.key,
    this.fontSize = 22,
    this.centered = true,
  });

  final double fontSize;
  final bool centered;

  static const Color _brand = AuthColors.brand;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      tr('KOKO Delivery'),
      style: AppText.style(
        color: _brand,
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
    );
    return centered ? Center(child: text) : text;
  }
}

/// Compact Ethiopian flag mark + +251 prefix for phone fields.
class EthiopiaPhonePrefix extends StatelessWidget {
  const EthiopiaPhonePrefix({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _EthiopiaFlag(width: 22, height: 15),
        const SizedBox(width: 8),
        Text(
          '+251',
          style: AppText.style(
            color: const Color(0xFF222222),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 1,
          height: 18,
          color: const Color(0xFFE8E8E8),
        ),
      ],
    );
  }
}

class _EthiopiaFlag extends StatelessWidget {
  const _EthiopiaFlag({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                Expanded(child: Container(color: const Color(0xFF078930))),
                Expanded(child: Container(color: const Color(0xFFFCDD09))),
                Expanded(child: Container(color: const Color(0xFFDA121A))),
              ],
            ),
            Center(
              child: Container(
                width: height * 0.72,
                height: height * 0.72,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F47AF),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.star_rounded,
                    size: height * 0.48,
                    color: const Color(0xFFFCDD09),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
