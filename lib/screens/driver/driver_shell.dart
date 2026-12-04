import 'dart:async';

import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:provider/provider.dart';

import '../../providers/driver_provider.dart';
import '../../widgets/driver_ui.dart';
import '../../core/api/api_config.dart';
import '../../widgets/rudder_bottom_nav.dart';
import 'driver_deliveries_screen.dart';
import 'driver_earnings_screen.dart';
import 'driver_home_screen.dart';
import 'driver_profile_screen.dart';

/// Driver shell — Home / Deliveries / Earnings / Profile.
/// IndexedStack keeps an active delivery reachable while switching tabs.
class DriverShell extends StatefulWidget {
  const DriverShell({super.key});

  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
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
    context.read<DriverProvider>().refresh();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  final _pages = const [
    DriverHomeScreen(),
    DriverDeliveriesScreen(embedded: true),
    DriverEarningsScreen(embedded: true),
    DriverProfileScreen(),
  ];

  static List<RudderNavItem> get _navItems => [
    RudderNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: tr('Home'),
    ),
    RudderNavItem(
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      label: tr('Deliveries'),
    ),
    RudderNavItem(
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments_rounded,
      label: tr('Earnings'),
    ),
    RudderNavItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: tr('Profile'),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final hasActive = context.watch<DriverProvider>().activeDelivery != null;

    return Scaffold(
      backgroundColor: DriverUi.page,
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasActive && _index != 0)
            Material(
              color: DriverUi.accent,
              child: InkWell(
                onTap: () => setState(() => _index = 0),
                child: SafeArea(
                  top: false,
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.delivery_dining_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr('Active delivery in progress — tap to return'),
                            style: DriverUi.button(size: 13),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          RudderBottomNav(
            items: _navItems,
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
          ),
        ],
      ),
    );
  }
}
