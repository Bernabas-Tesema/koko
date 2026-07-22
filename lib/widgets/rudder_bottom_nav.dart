import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RudderNavItem {
  const RudderNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Floating pill bottom bar with a raised center “rudder” hub.
class RudderBottomNav extends StatelessWidget {
  const RudderBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.centerIndex,
  });

  final List<RudderNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Index that sits as the raised center hub. Defaults to middle item.
  final int? centerIndex;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _accent = Color(0xFFFF6B00);
  static const Color _hint = Color(0xFF9E9E9E);

  @override
  Widget build(BuildContext context) {
    assert(items.length >= 3 && items.length <= 5);
    final hub = centerIndex ?? (items.length ~/ 2);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height: 88 + bottomInset,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 16,
            right: 16,
            bottom: 10 + bottomInset * 0.35,
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    if (i == hub)
                      const Expanded(child: SizedBox())
                    else
                      Expanded(
                        child: _SideItem(
                          item: items[i],
                          selected: currentIndex == i,
                          onTap: () => onTap(i),
                        ),
                      ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 28 + bottomInset * 0.35,
            child: _RudderHub(
              item: items[hub],
              selected: currentIndex == hub,
              onTap: () => onTap(hub),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final RudderNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? RudderBottomNav._orange : RudderBottomNav._hint;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 220),
            scale: selected ? 1.1 : 1,
            child: Icon(
              selected ? item.activeIcon : item.icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RudderHub extends StatelessWidget {
  const _RudderHub({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final RudderNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 240),
        scale: selected ? 1.05 : 1,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [RudderBottomNav._orange, RudderBottomNav._accent],
            ),
            boxShadow: [
              BoxShadow(
                color: RudderBottomNav._orange.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Rudder spokes
              ...List.generate(4, (i) {
                return Transform.rotate(
                  angle: i * 0.785398, // 45°
                  child: Container(
                    width: 2,
                    height: 34,
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                );
              }),
              Icon(
                selected ? item.activeIcon : item.icon,
                color: Colors.white,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
