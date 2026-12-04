import 'api_session.dart';

/// API base URL and feature flags for KOKO Delivery.
class ApiConfig {
  ApiConfig._();

  /// Override at build time: `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );

  /// When false, repositories use local BusinessProvider seed data.
  static const bool _forceRemote = bool.fromEnvironment(
    'USE_REMOTE_API',
    defaultValue: false,
  );

  /// Remote mode is on whenever the user signed in through the API (or it is
  /// forced at build time). Demo accounts keep using local seed data.
  static bool get useRemoteApi => _forceRemote || ApiSession.isSignedIn;

  /// Platform commission rate applied to restaurant subtotal (after discounts).
  static const double platformCommissionRate = 0.15;
}
