import 'package:flutter/material.dart';

import '../../widgets/rudder_bottom_nav.dart';
import 'business_home_screen.dart';
import 'business_menu_screen.dart';
import 'business_orders_screen.dart';
import 'business_profile_screen.dart';

/// Bottom navigation shell for the business owner role.
class BusinessShell extends StatefulWidget {
  const BusinessShell({super.key});

  @override
  State<BusinessShell> createState() => _BusinessShellState();
}

class _BusinessShellState extends State<BusinessShell> {
  int _index = 0;

  final _pages = const [
    BusinessHomeScreen(),
    BusinessOrdersScreen(),
    BusinessMenuScreen(),
    BusinessProfileScreen(),
  ];

  static const _navItems = [
    RudderNavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Home',
    ),
    RudderNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Orders',
    ),
    RudderNavItem(
      icon: Icons.restaurant_menu_outlined,
      activeIcon: Icons.restaurant_menu_rounded,
      label: 'Menu',
    ),
    RudderNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  Future<void> _refreshCurrentTab() async {
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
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
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          );
        },
        child: RefreshIndicator(
          key: ValueKey(_index),
          color: const Color(0xFFF59E0B),
          onRefresh: _refreshCurrentTab,
          child: IndexedStack(
            index: _index,
            children: _pages,
          ),
        ),
      ),
      bottomNavigationBar: RudderBottomNav(
        items: _navItems,
        currentIndex: _index,
        centerIndex: 2, // Menu as rudder hub
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
