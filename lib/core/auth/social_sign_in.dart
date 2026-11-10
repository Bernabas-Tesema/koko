import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'social_auth_config.dart';

class SocialIdentity {
  const SocialIdentity({
    required this.provider,
    required this.subject,
    required this.name,
    this.email,
  });

  final String provider;
  final String subject;
  final String name;
  final String? email;
}

class SocialAuthException implements Exception {
  SocialAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SocialSignIn {
  static bool _googleReady = false;

  static bool get _isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static Future<SocialIdentity?> google() async {
    await _ensureGoogle();
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw SocialAuthException(
        'Google Sign-In is available on Android and iPhone.',
      );
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final email = account.email.trim();
      final display = (account.displayName ?? '').trim();
      return SocialIdentity(
        provider: 'google',
        subject: account.id,
        name: display.isEmpty ? _nameFromEmail(email) : display,
        email: email.isEmpty ? null : email,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      final detail = error.description?.trim();
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
          (detail != null && detail.isNotEmpty)) {
        throw SocialAuthException(
          detail?.isNotEmpty == true
              ? detail!
              : 'Google Sign-In is not configured for this app yet.',
        );
      }
      throw SocialAuthException('Google Sign-In could not finish.');
    }
  }

  static Future<SocialIdentity?> apple() async {
    final available = await SignInWithApple.isAvailable();
    if (!available) {
      throw SocialAuthException(
        'Apple Sign-In is available on iPhone and iPad.',
      );
    }
    if (!_isApplePlatform &&
        (SocialAuthConfig.appleServiceId.isEmpty ||
            SocialAuthConfig.appleRedirectUri.isEmpty)) {
      throw SocialAuthException(
        'Apple Sign-In on this device needs an Apple Services ID. On iPhone it uses the Apple ID already on the device.',
      );
    }
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        webAuthenticationOptions: _isApplePlatform
            ? null
            : WebAuthenticationOptions(
                clientId: SocialAuthConfig.appleServiceId,
                redirectUri: Uri.parse(SocialAuthConfig.appleRedirectUri),
              ),
      );
      final subject = credential.userIdentifier?.trim() ?? '';
      if (subject.isEmpty) {
        throw SocialAuthException('Apple did not return an account.');
      }
      final name = [
        credential.givenName?.trim() ?? '',
        credential.familyName?.trim() ?? '',
      ].where((part) => part.isNotEmpty).join(' ');
      final email = credential.email?.trim();
      return SocialIdentity(
        provider: 'apple',
        subject: subject,
        name: name.isEmpty ? _nameFromEmail(email ?? '') : name,
        email: (email == null || email.isEmpty) ? null : email,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw SocialAuthException(
        error.message.isEmpty ? 'Apple Sign-In could not finish.' : error.message,
      );
    } on SignInWithAppleNotSupportedException {
      throw SocialAuthException(
        'Apple Sign-In is available on iPhone and iPad.',
      );
    }
  }

  static Future<void> signOut() async {
    if (!_googleReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }

  static Future<void> _ensureGoogle() async {
    final iosId = SocialAuthConfig.googleIosClientId.trim();
    final serverId = SocialAuthConfig.googleServerClientId.trim();
    final appleOs = _isApplePlatform;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    if (android && serverId.isEmpty) {
      throw SocialAuthException(
        'Add your Google web client ID. Create it in Google Cloud, register package com.kokodelivery.koko_delivery, then set GOOGLE_SERVER_CLIENT_ID.',
      );
    }
    if (appleOs && iosId.isEmpty) {
      throw SocialAuthException(
        'Add your Google iOS client ID for bundle com.kokodelivery.kokoDelivery, then set GOOGLE_IOS_CLIENT_ID and the reversed client URL scheme.',
      );
    }
    if (!android && !appleOs && serverId.isEmpty && iosId.isEmpty) {
      throw SocialAuthException(
        'Google Sign-In is set up for the Android and iPhone apps.',
      );
    }
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(
      clientId: iosId.isEmpty ? null : iosId,
      serverClientId: serverId.isEmpty ? null : serverId,
    );
    _googleReady = true;
  }

  static String _nameFromEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return 'KOKO Customer';
    return email.substring(0, at);
  }
}
