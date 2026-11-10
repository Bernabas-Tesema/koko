/// Google and Apple client IDs.
///
/// Leave a value empty until you have it. The sign-in buttons stay in the app
/// and explain what is missing instead of opening a broken Google or Apple sheet.
///
/// Google (Cloud Console → APIs & Services → Credentials):
/// - [googleServerClientId]: the **Web** client ID. Required on Android.
///   Package name must be `com.kokodelivery.koko_delivery`, with your debug
///   and release SHA-1 registered on an Android OAuth client.
/// - [googleIosClientId]: the **iOS** client ID. Bundle ID must be
///   `com.kokodelivery.kokoDelivery`. The reversed client ID is the URL
///   scheme in `ios/Runner/Info.plist`.
///
/// Apple: Sign in with Apple is enabled in `ios/Runner/Runner.entitlements`.
/// Turn the capability on for this App ID in the Apple Developer account.
/// [appleServiceId] and [appleRedirectUri] are only for Android / web.
class SocialAuthConfig {
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '173826852889-1i4qc1je298p0qbrbu96sbric47au0lf.apps.googleusercontent.com',
  );

  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '173826852889-5vu87d4jo3tvbh07tvuos0ld11uom8sb.apps.googleusercontent.com',
  );

  static const String appleServiceId = String.fromEnvironment(
    'APPLE_SERVICE_ID',
    defaultValue: '',
  );

  static const String appleRedirectUri = String.fromEnvironment(
    'APPLE_REDIRECT_URI',
    defaultValue: '',
  );
}
