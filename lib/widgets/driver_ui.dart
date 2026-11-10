import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_colors.dart';

/// Shared typography + surfaces for the driver module (Plus Jakarta Sans only).
class DriverUi {
  DriverUi._();

  static const Color page = Color(0xFFFFFBF5);
  static const Color card = Colors.white;
  static const Color ink = AppColors.textPrimary;
  static const Color muted = AppColors.textSecondary;
  static const Color brand = AppColors.primary;
  static const Color accent = AppColors.accent;

  static TextStyle display({Color? color, double size = 24}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? ink,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        height: 1.2,
      );

  static TextStyle title({Color? color, double size = 17}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? ink,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      );

  static TextStyle subtitle({Color? color, double size = 14}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? muted,
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.35,
      );

  static TextStyle body({Color? color, double size = 14}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? ink,
        fontSize: size,
        fontWeight: FontWeight.w500,
        height: 1.4,
      );

  static TextStyle label({Color? color, double size = 12}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? muted,
        fontSize: size,
        fontWeight: FontWeight.w600,
      );

  static TextStyle button({Color? color, double size = 15}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w800,
      );

  static TextStyle money({Color? color, double size = 18}) =>
      GoogleFonts.plusJakartaSans(
        color: color ?? brand,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      );

  static BoxDecoration cardDecoration({
    Color? borderColor,
    double radius = 18,
  }) {
    return BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(radius),
      border: borderColor != null ? Border.all(color: borderColor) : null,
      boxShadow: const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  static Widget sectionTitle(String text, {Widget? trailing}) {
    return Row(
      children: [
        Expanded(child: Text(text, style: title(size: 18))),
        if (trailing != null) trailing,
      ],
    );
  }

  static Widget softChip({
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: label(color: color, size: 11).copyWith(fontWeight: FontWeight.w800)),
    );
  }
}

class DriverScaffold extends StatelessWidget {
  const DriverScaffold({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.leading,
    this.bottom,
    this.floatingActionButton,
    this.extendBody = false,
  });

  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverUi.page,
      extendBody: extendBody,
      appBar: title == null
          ? null
          : AppBar(
              backgroundColor: DriverUi.page,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: false,
              leading: leading,
              title: Text(title!, style: DriverUi.title(size: 20)),
              actions: actions,
              bottom: bottom,
            ),
      floatingActionButton: floatingActionButton,
      body: body,
    );
  }
}
