import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

/// Small, consistent building blocks for the KOKO look:
/// flat white surfaces, black primary actions, green accents.
class KText {
  KText._();

  static TextStyle h1([Color color = AppColors.textPrimary]) =>
      AppText.style(fontSize: 28, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.6, height: 1.15);
  static TextStyle h2([Color color = AppColors.textPrimary]) =>
      AppText.style(fontSize: 20, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.3);
  static TextStyle title([Color color = AppColors.textPrimary]) =>
      AppText.style(fontSize: 16, fontWeight: FontWeight.w700, color: color);
  static TextStyle body([Color color = AppColors.textPrimary]) =>
      AppText.style(fontSize: 14, fontWeight: FontWeight.w500, color: color, height: 1.35);
  static TextStyle muted([double size = 13]) =>
      AppText.style(fontSize: size, fontWeight: FontWeight.w500, color: AppColors.textSecondary, height: 1.35);
  static TextStyle label([Color color = AppColors.textPrimary]) =>
      AppText.style(fontSize: 12, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.2);
}

class KSectionTitle extends StatelessWidget {
  const KSectionTitle(this.title, {super.key, this.action, this.onAction, this.padding});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(16, 24, 8, 10),
      child: Row(
        children: [
          Expanded(child: Text(tr(title), style: KText.h2())),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Text(action!), const Icon(Icons.arrow_forward_rounded, size: 18)],
              ),
            ),
        ],
      ),
    );
  }
}

class KPill extends StatelessWidget {
  const KPill({super.key, required this.label, this.icon, this.selected = false, this.onTap, this.dense = false});

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textPrimary;
    return Material(
      color: selected ? AppColors.ink : AppColors.inputFill,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 14, vertical: dense ? 7 : 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
              Text(tr(label), style: AppText.style(fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status chip: green for good, amber for waiting, red for problems.
class KBadge extends StatelessWidget {
  const KBadge(this.label, {super.key, this.tone = KTone.neutral, this.icon});

  final String label;
  final KTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      KTone.good => (AppColors.primarySoft, AppColors.primaryDark),
      KTone.warn => (const Color(0xFFFFF4DB), const Color(0xFF8A5A00)),
      KTone.bad => (const Color(0xFFFFE9E5), AppColors.error),
      KTone.dark => (AppColors.ink, Colors.white),
      KTone.neutral => (AppColors.inputFill, AppColors.textPrimary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
          Text(tr(label), style: AppText.style(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}

enum KTone { good, warn, bad, dark, neutral }

KTone toneForStatus(String status) {
  switch (status) {
    case 'delivered':
      return KTone.good;
    case 'cancelled':
    case 'rejected':
      return KTone.bad;
    case 'awaiting_payment':
    case 'pending':
      return KTone.warn;
    default:
      return KTone.dark;
  }
}

/// Full-width sticky bottom action, Uber-style.
class KBottomAction extends StatelessWidget {
  const KBottomAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.trailing,
    this.top,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final String? trailing;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (top != null) ...[top!, const SizedBox(height: 10)],
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              onPressed: loading ? null : onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                disabledBackgroundColor: AppColors.ink2,
              ),
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Text(tr(label),
                            textAlign: trailing == null ? TextAlign.center : TextAlign.start,
                            style: AppText.style(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ),
                        if (trailing != null)
                          Text(trailing!, style: AppText.style(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// List row with a leading icon tile.
class KTile extends StatelessWidget {
  const KTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.iconBg,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? iconBg;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: iconBg ?? AppColors.inputFill, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 21, color: iconColor ?? AppColors.textPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(title), style: KText.title()),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: KText.muted(), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class KDivider extends StatelessWidget {
  const KDivider({super.key, this.thick = false});

  final bool thick;

  @override
  Widget build(BuildContext context) => thick
      ? Container(height: 8, color: AppColors.canvas)
      : const Divider(height: 1, thickness: 1, color: AppColors.border, indent: 16, endIndent: 16);
}

/// Language toggle chip: EN / አማ.
class KLanguageSwitch extends StatelessWidget {
  const KLanguageSwitch({super.key, required this.isAmharic, required this.onChanged, this.dark = false});

  final bool isAmharic;
  final ValueChanged<String> onChanged;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    Widget seg(String code, String label) {
      final on = (code == 'am') == isAmharic;
      return GestureDetector(
        onTap: () => onChanged(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? (dark ? Colors.white : AppColors.ink) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(tr(label),
            style: AppText.style(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: on ? (dark ? AppColors.ink : Colors.white) : (dark ? Colors.white70 : AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.14) : AppColors.inputFill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [seg('en', 'EN'), seg('am', 'አማ')]),
    );
  }
}
