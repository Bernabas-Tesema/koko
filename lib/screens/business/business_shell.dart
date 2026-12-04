import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_config.dart';
import '../../providers/business_provider.dart';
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

  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    // New orders and offers arrive without a manual refresh.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _sync());
  }

  void _sync() {
    if (!mounted || !ApiConfig.useRemoteApi) return;
    context.read<BusinessProvider>().refreshFromApi();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  final _pages = const [
    BusinessHomeScreen(),
    BusinessOrdersScreen(),
    BusinessMenuScreen(),
    BusinessAnalyticsScreen(embedded: true),
    BusinessProfileScreen(),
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
      icon: Icons.restaurant_menu_outlined,
      activeIcon: Icons.restaurant_menu_rounded,
      label: tr('Menu'),
    ),
    RudderNavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: tr('Reports'),
    ),
    RudderNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: tr('Profile'),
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
          color: const Color(0xFF06C167),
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
