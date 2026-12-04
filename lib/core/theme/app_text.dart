import 'package:flutter/material.dart';

/// Bundled typography: Plus Jakarta Sans for Latin text with Noto Sans
/// Ethiopic as the fallback so Amharic (Ge'ez script) always renders.
class AppText {
  AppText._();

  static const String family = 'PlusJakartaSans';
  static const List<String> fallback = ['NotoSansEthiopic'];

  static TextStyle style({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: family,
      fontFamilyFallback: fallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontStyle: fontStyle,
      decoration: decoration,
    );
  }

  static TextTheme textTheme([TextTheme? base]) {
    final t = base ?? ThemeData.light().textTheme;
    return t.apply(fontFamily: family, fontFamilyFallback: fallback);
  }
}
