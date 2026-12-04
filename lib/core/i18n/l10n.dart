import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/api_session.dart';
import 'am.dart';

/// App language (English / Amharic).
///
/// Strings are written in English in the code and wrapped in [tr]; [amharic]
/// holds the translations. Switching language rebuilds the whole widget tree,
/// so screens need no extra wiring.
class L10n extends ChangeNotifier {
  L10n._();
  static final L10n instance = L10n._();

  static const _prefsKey = 'koko_language';
  static const supported = ['en', 'am'];

  String _lang = 'en';
  String get lang => _lang;
  bool get isAmharic => _lang == 'am';
  Locale get locale => Locale(_lang);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null && supported.contains(saved)) _lang = saved;
    } catch (_) {}
    ApiSession.language = _lang;
  }

  Future<void> setLanguage(String lang, {BuildContext? context}) async {
    if (!supported.contains(lang) || lang == _lang) return;
    _lang = lang;
    ApiSession.language = lang;
    notifyListeners();
    if (context != null && context.mounted) _rebuildAll(context);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, lang);
    } catch (_) {}
    // The server sends SMS and notifications in the user's language.
    if (ApiSession.isSignedIn) {
      ApiClient().post('/auth/language/', body: {'language': lang}).then((_) {}, onError: (_) {});
    }
  }

  void toggle(BuildContext context) => setLanguage(isAmharic ? 'en' : 'am', context: context);

  static void _rebuildAll(BuildContext context) {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }
}

/// Translates an English UI string. `{name}` placeholders are filled from [params].
String tr(String en, [Map<String, Object?> params = const {}]) {
  var out = L10n.instance.isAmharic ? (amharic[en] ?? en) : en;
  params.forEach((k, v) => out = out.replaceAll('{$k}', '${v ?? ''}'));
  return out;
}

/// Order status label in the current language.
String statusLabel(String status) => tr(_statusEn[status] ?? status.replaceAll('_', ' '));

const _statusEn = {
  'awaiting_payment': 'Awaiting payment',
  'pending': 'Order placed',
  'accepted': 'Accepted',
  'preparing': 'Preparing',
  'ready': 'Ready for pickup',
  'driver_assigned': 'Courier assigned',
  'driver_accepted': 'Courier on the way to restaurant',
  'arrived_at_restaurant': 'Courier at restaurant',
  'picked_up': 'Picked up',
  'on_the_way': 'On the way',
  'arrived_at_customer': 'Courier has arrived',
  'delivered': 'Delivered',
  'cancelled': 'Cancelled',
  'rejected': 'Rejected',
};

/// Formats money as `ETB 1,250`.
String money(num value) {
  final fixed = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${tr('ETB')} $whole${parts.length > 1 ? '.${parts[1]}' : ''}';
}
