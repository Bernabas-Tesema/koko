import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists the JWT pair returned by `/auth/login/` so every API call is
/// authenticated and the session survives app restarts.
class ApiSession {
  ApiSession._();

  static const _key = 'koko_session_v1';

  static String? access;
  static String? refresh;
  static Map<String, dynamic>? user;

  /// Current UI language, sent as `Accept-Language` so the server answers
  /// (errors, notifications, SMS) in the same language.
  static String language = 'en';

  static bool get isSignedIn => access != null && access!.isNotEmpty;

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      access = map['access'] as String?;
      refresh = map['refresh'] as String?;
      user = (map['user'] as Map?)?.cast<String, dynamic>();
    } catch (_) {
      // Corrupt or unavailable storage: start signed out.
    }
  }

  static Future<void> save({String? access, String? refresh, Map? user}) async {
    if (access != null) ApiSession.access = access;
    if (refresh != null) ApiSession.refresh = refresh;
    if (user != null) ApiSession.user = user.cast<String, dynamic>();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({'access': ApiSession.access, 'refresh': ApiSession.refresh, 'user': ApiSession.user}),
      );
    } catch (_) {}
  }

  /// Stores tokens from a login / register payload (`{access, refresh, user}`).
  static Future<void> saveFromPayload(Map data) {
    final tokens = data['tokens'] is Map ? data['tokens'] as Map : data;
    return save(
      access: tokens['access']?.toString(),
      refresh: tokens['refresh']?.toString(),
      user: data['user'] is Map ? data['user'] as Map : null,
    );
  }

  static Future<void> clear() async {
    access = null;
    refresh = null;
    user = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
