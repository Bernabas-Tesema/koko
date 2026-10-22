import 'package:flutter/material.dart';

import '../../widgets/rudder_bottom_nav.dart';
import 'business_analytics_screen.dart';
import 'business_home_screen.dart';
import 'business_menu_screen.dart';
import 'business_orders_screen.dart';
import 'business_profile_screen.dart';

/// Bottom navigation shell for the business owner role.
/// IndexedStack keeps order tab state alive while switching tabs.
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
    BusinessAnalyticsScreen(embedded: true),
    BusinessProfileScreen(),
  ];

  static const _navItems = [
    RudderNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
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
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Reports',
    ),
    RudderNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  Future<void> _refreshCurrentTab() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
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
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}
