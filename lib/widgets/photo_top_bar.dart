import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';

/// Horizontal bar and accent line that sit above a full photo.
class PhotoTopBar extends StatelessWidget {
  const PhotoTopBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  static const Color bar = Color(0xFFF6F6F6);
  static const Color ink = Color(0xFF222222);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bar,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    color: ink,
                  ),
                  Expanded(
                    child: Text(tr(title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.style(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                  const SizedBox(width: 8),
                ],
              ),
            ),
            const PhotoAccentLine(),
          ],
        ),
      ),
    );
  }
}

class PhotoAccentLine extends StatelessWidget {
  const PhotoAccentLine({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 4,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF06C167), Color(0xFF05944F)],
          ),
        ),
      ),
    );
  }
}
