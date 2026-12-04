import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:geolocator/geolocator.dart';
import 'package:koko_delivery/core/theme/app_text.dart';

import '../../widgets/auth_page_decor.dart';
import '../auth/login_screen.dart';

class LanguageLocationScreen extends StatefulWidget {
  const LanguageLocationScreen({super.key});

  @override
  State<LanguageLocationScreen> createState() => _LanguageLocationScreenState();
}

class _LanguageLocationScreenState extends State<LanguageLocationScreen> {
  static const _brand = Color(0xFF06C167);
  static const double _topIconSize = 26;
  static const double _brandIconSize = 30;
  static const double _languageIconSize = 32;
  static const double _selectionIconSize = 24;
  String get _language => L10n.instance.isAmharic ? tr('Amharic') : tr('English');
  bool _checkingLocation = false;

  Future<void> _continue() async {
    setState(() => _checkingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await _showLocationPrompt();
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          await _showLocationPrompt();
        }
      }
    } catch (_) {
      if (mounted) await _showLocationPrompt();
    } finally {
      if (mounted) setState(() => _checkingLocation = false);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _showLocationPrompt() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.location_on_rounded, color: _brand, size: 54),
        title: Text(tr('Turn on location?')),
        content: Text(
          tr('Location helps us suggest nearby delivery options. You can continue using KOKO Delivery from anywhere in Ethiopia.'),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Continue')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await Geolocator.openLocationSettings();
            },
            child: Text(tr('Open settings')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.page,
      body: AuthPageDecor(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.restaurant_rounded,
                      color: _brand,
                      size: _brandIconSize,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: KokoBrandTitle(fontSize: 20, centered: false),
                    ),
                    _smallIcon(Icons.language_rounded),
                    const SizedBox(width: 10),
                    _smallIcon(Icons.location_on_outlined),
                  ],
                ),
                const SizedBox(height: 26),
                const Center(
                  child: AuthHeroImage(
                    asset: 'assets/images/del_icon.jpg',
                    width: 150,
                    height: 112,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  tr('Select language'),
                  style: AppText.style(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                tr('Welcome to fresh food and fast delivery across Ethiopia.'),
                style: AppText.style(
                  color: Colors.black54,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF078930),
                      Color(0xFFFCDD09),
                      Color(0xFFDA121A),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _languageTile('English', Icons.language_rounded),
              const SizedBox(height: 14),
              _languageTile('Amharic', Icons.translate_rounded),
              const SizedBox(height: 38),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _checkingLocation ? null : _continue,
                  icon: _checkingLocation
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(
                    tr('Save & Continue'),
                    style: AppText.style(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    disabledBackgroundColor: _brand.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _smallIcon(IconData icon) => SizedBox(
    width: 32,
    height: 32,
    child: Icon(icon, size: _topIconSize, color: Colors.black54),
  );

  Widget _languageTile(String language, IconData icon) {
    final selected = _language == language;
    return InkWell(
      onTap: () => L10n.instance.setLanguage(language == 'Amharic' ? 'am' : 'en', context: context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFE7F8EF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? _brand : const Color(0xFFE8E8E8),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                size: _languageIconSize,
                color: selected ? _brand : Colors.black54,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              language == 'Amharic' ? 'አማርኛ' : 'English',
              style: AppText.style(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: _selectionIconSize,
              color: selected ? _brand : Colors.black26,
            ),
          ],
        ),
      ),
    );
  }
}
