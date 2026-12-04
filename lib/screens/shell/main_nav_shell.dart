import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../providers/app_providers.dart';
import '../../widgets/rudder_bottom_nav.dart';
import '../cart/cart_screen.dart';
import '../favorites/favorites_tab.dart';
import '../home/home_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_tab.dart';

class MainNavShell extends StatefulWidget {
  const MainNavShell({super.key});

  @override
  State<MainNavShell> createState() => _MainNavShellState();
}

class _MainNavShellState extends State<MainNavShell> {
  int _index = 0;

  final _pages = const [
    HomeScreen(),
    OrdersScreen(),
    FavoritesTab(),
    ProfileTab(),
  ];

  static List<RudderNavItem> get _navItems => [
    RudderNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: tr('Home'),
    ),
    RudderNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: tr('Orders'),
    ),
    RudderNavItem(
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
      label: tr('Favorites'),
    ),
    RudderNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: tr('Profile'),
    ),
  ];

  Future<void> _refreshCurrentTab() async {
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartProvider>().itemCount;

    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.02, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          );
        },
        child: RefreshIndicator(
          key: ValueKey(_index),
          color: const Color(0xFF06C167),
          onRefresh: _refreshCurrentTab,
          child: IndexedStack(
            index: _index,
            children: _pages,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: AnimatedScale(
          scale: cartCount > 0 ? 1 : 0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutBack,
          child: cartCount > 0
              ? FloatingActionButton.extended(
                  backgroundColor: const Color(0xFF000000),
                  foregroundColor: Colors.white,
                  elevation: 6,
                  onPressed: () => context.pushFadeSlide(const CartScreen()),
                  icon: Badge(
                    isLabelVisible: cartCount > 0,
                    label: Text('$cartCount'),
                    child: const Icon(Icons.shopping_bag_rounded),
                  ),
                  label: Text(
                    tr('Cart'),
                    style: AppText.style(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: RudderBottomNav(
        items: _navItems,
        currentIndex: _index,
        centerIndex: 0,
        prominent: true,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
