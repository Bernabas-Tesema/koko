import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../core/navigation/role_home.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../providers/app_providers.dart';
import '../../providers/catalog_provider.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final auth = context.read<AuthProvider>();
    final catalog = context.read<CatalogProvider>();
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      auth.restoreSession(),
      catalog.load().timeout(const Duration(seconds: 6), onTimeout: () {}),
    ]);
    if (!mounted) return;
    final restored = results[1] == true;
    if (restored) {
      goToRoleHome(context, auth.role);
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => const OnboardingScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          Center(
            child: FadeTransition(
              opacity: fade,
              child: ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.0).animate(fade),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'KOKO',
                      style: AppText.style(
                        color: Colors.black,
                        fontSize: 56,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                      ),
                    ),
                    Text(
                      tr('Eats'),
                      style: AppText.style(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 0.9),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Column(
              children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black),
                ),
                const SizedBox(height: 14),
                Text(
                  tr('Arba Minch, delivered.'),
                  style: AppText.style(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
