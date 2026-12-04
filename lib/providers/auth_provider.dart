import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/api/api_client.dart';
import '../core/api/api_session.dart';
import '../core/auth/social_sign_in.dart';
import '../models/user_role.dart';

class AuthAccount {
  AuthAccount({
    required this.phone,
    this.password = '',
    this.carrier = 'Ethio telecom',
    required this.role,
    required this.fullName,
    this.adminIssued = false,
    this.phoneVerified = false,
    this.needsPasswordSetup = false,
    this.status = 'active',
    this.externalId,
  });

  final String phone;
  String password;
  final String carrier;
  final UserRole role;
  String fullName;
  final bool adminIssued;
  bool phoneVerified;
  bool needsPasswordSetup;
  String status;
  final String? externalId;
}

enum OtpPurpose {
  register,
  verifyPhone,
  activateAccount,
  resetPassword;

  String get apiValue {
    switch (this) {
      case OtpPurpose.register:
        return 'register';
      case OtpPurpose.verifyPhone:
        return 'verify_phone';
      case OtpPurpose.activateAccount:
        return 'activate_account';
      case OtpPurpose.resetPassword:
        return 'reset_password';
    }
  }
}

class OtpSession {
  OtpSession({
    required this.phone,
    required this.code,
    required this.purpose,
    required this.expiresAt,
    required this.lastSentAt,
  });

  final String phone;
  String code;
  final OtpPurpose purpose;
  DateTime expiresAt;
  DateTime lastSentAt;
  int attempts = 0;
  int sendCount = 1;
  bool used = false;
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Mock auth directory + OTP rules mirroring the Django backend contract.
/// Production apps should call the API; OTP codes must come from SMS, not UI hardcoding.
class AuthProvider extends ChangeNotifier {
  static const int otpLength = 6;
  static const Duration otpTtl = Duration(minutes: 5);
  static const Duration resendCooldown = Duration(seconds: 60);
  static const int maxVerifyAttempts = 5;
  static const int maxSendPerHour = 5;

  bool _isAuthenticated = false;
  String _phone = '';
  String _fullName = '';
  UserRole _role = UserRole.customer;
  bool _adminIssued = false;

  final _random = Random();
  final Map<String, OtpSession> _otpByKey = {};

  final List<AuthAccount> _accounts = [
    // Admin-created driver — activate via OTP then set password (demo already activated)
    AuthAccount(
      phone: '0913261014',
      password: '12341234',
      carrier: 'Ethio telecom',
      role: UserRole.driver,
      fullName: 'KOKO Driver',
      adminIssued: true,
      phoneVerified: true,
      needsPasswordSetup: false,
      status: 'active',
    ),
    // Admin-created restaurant — demo already activated
    AuthAccount(
      phone: '0911000000',
      password: '12341234',
      carrier: 'Safaricom',
      role: UserRole.businessOwner,
      fullName: 'Secha Kitchen Owner',
      adminIssued: true,
      phoneVerified: true,
      needsPasswordSetup: false,
      status: 'active',
    ),
    // Demo customer already active
    AuthAccount(
      phone: '0911223344',
      password: '12345678',
      carrier: 'Ethio telecom',
      role: UserRole.customer,
      fullName: 'KOKO Customer',
      phoneVerified: true,
      status: 'active',
    ),
    // Admin
    AuthAccount(
      phone: '0979858938',
      password: '12341234',
      carrier: 'Ethio telecom',
      role: UserRole.admin,
      fullName: 'KOKO Admin',
      phoneVerified: true,
      status: 'active',
    ),
  ];

  bool get isAuthenticated => _isAuthenticated;
  String get phone => _phone;
  String get email => _phone;
  String get fullName => _fullName;
  UserRole get role => _role;
  String get carrier => _findByPhone(_phone)?.carrier ?? '';
  bool get isAdminIssuedAccount => _adminIssued;

  static String normalizePhone(String phone) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('251') && digits.length >= 12) {
      digits = digits.substring(3);
    }
    if (digits.startsWith('0') && digits.length == 10) {
      digits = digits.substring(1);
    }
    return digits;
  }

  static String displayPhone(String phone) {
    final n = normalizePhone(phone);
    return n.isEmpty ? phone : '+251$n';
  }

  AuthAccount? _findByPhone(String phone) {
    final normalized = normalizePhone(phone);
    for (final account in _accounts) {
      if (normalizePhone(account.phone) == normalized) return account;
    }
    return null;
  }

  String _otpKey(String phone, OtpPurpose purpose) =>
      '${normalizePhone(phone)}:${purpose.name}';

  String _generateOtpCode() =>
      List.generate(otpLength, (_) => _random.nextInt(10)).join();

  /// Sends a 6-digit OTP. In DEBUG builds returns the code for local testing only.
  Future<String?> sendOtp({
    required String phone,
    required OtpPurpose purpose,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final normalized = normalizePhone(phone);
    if (normalized.length < 9) {
      throw AuthException('Enter a valid Ethiopian phone number');
    }

    if (purpose == OtpPurpose.activateAccount) {
      final account = _findByPhone(normalized);
      if (account == null || !account.adminIssued) {
        throw AuthException('No admin-issued account found for this phone');
      }
    }

    final key = _otpKey(normalized, purpose);
    final existing = _otpByKey[key];
    final now = DateTime.now();

    if (existing != null &&
        !existing.used &&
        now.difference(existing.lastSentAt) < resendCooldown) {
      final wait = resendCooldown.inSeconds -
          now.difference(existing.lastSentAt).inSeconds;
      throw AuthException('Wait ${wait}s before requesting another code');
    }

    if (existing != null && existing.sendCount >= maxSendPerHour) {
      throw AuthException('Too many OTP requests. Try again later');
    }

    final code = _generateOtpCode();
    _otpByKey[key] = OtpSession(
      phone: normalized,
      code: code,
      purpose: purpose,
      expiresAt: now.add(otpTtl),
      lastSentAt: now,
    )..sendCount = (existing?.sendCount ?? 0) + 1;

    // SMS would be sent by Django + provider here. Never hardcode OTP in production UI.
    if (kDebugMode) {
      debugPrint('KOKO OTP [$purpose] → +251$normalized : $code');
      return code;
    }
    return null;
  }

  Future<void> verifyOtp({
    required String phone,
    required String code,
    required OtpPurpose purpose,
  }) async {
    try {
      await ApiClient().post(
        '/auth/otp/verify/',
        body: {
          'phone': phone.trim(),
          'code': code.trim(),
          'purpose': purpose.apiValue,
        },
      );
      final account = _findByPhone(phone);
      if (account != null) account.phoneVerified = true;
      notifyListeners();
      return;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    } catch (error) {
      if (error is! http.ClientException) rethrow;
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));
    final key = _otpKey(phone, purpose);
    final session = _otpByKey[key];
    if (session == null || session.used) {
      throw AuthException('OTP not found. Request a new code');
    }
    if (DateTime.now().isAfter(session.expiresAt)) {
      throw AuthException('OTP expired. Request a new code');
    }
    if (session.attempts >= maxVerifyAttempts) {
      throw AuthException('Too many attempts. Request a new code');
    }
    if (session.code != code.trim()) {
      session.attempts += 1;
      throw AuthException('Invalid OTP');
    }

    session.used = true;
    final account = _findByPhone(phone);
    if (account != null) {
      account.phoneVerified = true;
    }
    notifyListeners();
  }

  Future<UserRole> login({
    required String phone,
    required String password,
  }) async {
    try {
      final data = await ApiClient().post(
        '/auth/login/',
        body: {'phone': phone.trim(), 'password': password},
      );
      if (data is Map) {
        final user = data['user'];
        if (user is Map) {
          await ApiSession.saveFromPayload(data);
          return _sessionFromApiUser(user);
        }
      }
    } on ApiException catch (error) {
      throw AuthException(error.message);
    } catch (error) {
      if (error is! http.ClientException) rethrow;
    }

    await Future<void>.delayed(const Duration(milliseconds: 600));
    final account = _findByPhone(phone);
    if (account == null) {
      throw AuthException('No account found for this phone number');
    }
    if (account.status == 'suspended') {
      throw AuthException('Account suspended');
    }
    if (account.needsPasswordSetup || account.password.isEmpty) {
      throw AuthException(
        'Activate your account first. Use Activate account below.',
      );
    }
    if (account.password != password) {
      throw AuthException('Incorrect password');
    }
    if (!account.phoneVerified && account.role == UserRole.customer) {
      throw AuthException('Verify your phone with OTP before logging in');
    }

    _sessionFromAccount(account);
    return account.role;
  }

  /// Customer self-registration. Returns the OTP when the server is in debug mode.
  Future<String?> registerCustomer({
    required String phone,
    required String password,
    required String name,
  }) async {
    if (password.trim().length < 6) {
      throw AuthException('Password must be at least 6 characters');
    }
    try {
      final data = await ApiClient().post(
        '/auth/register/',
        body: {
          'full_name': name.trim(),
          'phone': phone.trim(),
          'password': password,
        },
      );
      final normalized = data is Map && data['phone'] != null
          ? data['phone'].toString()
          : normalizePhone(phone);
      _rememberPendingCustomer(
        phone: normalized,
        password: password,
        name: name.trim(),
      );
      final debugCode = data is Map ? data['debug_code']?.toString() : null;
      return debugCode;
    } on ApiException catch (error) {
      throw AuthException(error.message);
    } catch (error) {
      if (error is! http.ClientException) rethrow;
    }

    final existing = _findByPhone(phone);
    if (existing != null) {
      throw AuthException('An account already exists for this phone');
    }
    _rememberPendingCustomer(
      phone: normalizePhone(phone),
      password: password,
      name: name.trim(),
    );
    return sendOtp(phone: phone, purpose: OtpPurpose.register);
  }

  void _rememberPendingCustomer({
    required String phone,
    required String password,
    required String name,
  }) {
    final normalized = normalizePhone(phone);
    final existing = _findByPhone(normalized);
    if (existing != null) {
      existing.password = password;
      existing.fullName = name;
      existing.phoneVerified = false;
      existing.status = 'pending';
    } else {
      _accounts.add(
        AuthAccount(
          phone: normalized,
          password: password,
          role: UserRole.customer,
          fullName: name,
          phoneVerified: false,
          status: 'pending',
        ),
      );
    }
    notifyListeners();
  }

  /// After customer OTP success — activate and sign in.
  Future<UserRole> activateCustomerAfterOtp(String phone) async {
    final account = _findByPhone(phone);
    if (account != null && account.password.isNotEmpty) {
      return login(phone: account.phone, password: account.password);
    }
    if (account == null || account.role != UserRole.customer) {
      throw AuthException('Customer account not found');
    }
    account.phoneVerified = true;
    account.status = 'active';
    _sessionFromAccount(account);
    return account.role;
  }

  Future<void> setPasswordAfterActivation({
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (password.trim().length < 6) {
      throw AuthException('Password must be at least 6 characters');
    }
    final account = _findByPhone(phone);
    if (account == null) {
      throw AuthException('Account not found');
    }
    if (!account.phoneVerified) {
      throw AuthException('Verify OTP before setting a password');
    }
    account.password = password;
    account.needsPasswordSetup = false;
    account.status = 'active';
    notifyListeners();
  }

  UserRole _sessionFromApiUser(Map user) {
    final role = _roleFromApi('${user['role'] ?? user['role_code'] ?? ''}');
    _phone = '${user['phone'] ?? ''}';
    _fullName = '${user['full_name'] ?? ''}';
    _role = role;
    _adminIssued = user['admin_issued'] == true;
    _isAuthenticated = true;
    notifyListeners();
    return role;
  }

  UserRole _roleFromApi(String code) {
    switch (code) {
      case 'admin':
      case 'super_admin':
        return UserRole.admin;
      case 'business_owner':
        return UserRole.businessOwner;
      case 'delivery_driver':
      case 'driver':
        return UserRole.driver;
      default:
        return UserRole.customer;
    }
  }

  void _sessionFromAccount(AuthAccount account) {
    _phone = account.phone;
    _fullName = account.fullName;
    _role = account.role;
    _adminIssued = account.adminIssued;
    _isAuthenticated = true;
    notifyListeners();
  }

  UserRole continueWithSocial({
    required String provider,
    required String subject,
    required String name,
    String? email,
  }) {
    final key = '$provider:$subject';
    AuthAccount? account;
    for (final item in _accounts) {
      if (item.externalId == key) {
        account = item;
        break;
      }
    }
    if (account == null) {
      final trimmed = name.trim();
      final display = trimmed.isEmpty || trimmed == 'KOKO Customer'
          ? _socialDisplayName(email)
          : trimmed;
      final contact = (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : key;
      account = AuthAccount(
        phone: contact,
        role: UserRole.customer,
        fullName: display,
        phoneVerified: true,
        status: 'active',
        externalId: key,
      );
      _accounts.add(account);
    }
    _sessionFromAccount(account);
    return account.role;
  }

  String _socialDisplayName(String? email) {
    final value = email?.trim() ?? '';
    final at = value.indexOf('@');
    if (at <= 0) return 'KOKO Customer';
    return value.substring(0, at);
  }

  void updateProfileName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _fullName = trimmed;
    final account = _findByPhone(_phone);
    if (account != null) account.fullName = trimmed;
    notifyListeners();
  }

  /// Restores a persisted API session (called once at startup).
  Future<bool> restoreSession() async {
    await ApiSession.load();
    final user = ApiSession.user;
    if (!ApiSession.isSignedIn || user == null) return false;
    _sessionFromApiUser(user);
    // Refresh the profile in the background; drops the session if revoked.
    unawaited(() async {
      try {
        final me = await ApiClient().get('/auth/me/');
        if (me is Map) {
          await ApiSession.save(user: me);
          _sessionFromApiUser(me);
        }
      } on ApiException catch (e) {
        if (e.statusCode == 401) logout();
      } catch (_) {}
    }());
    return true;
  }

  /// True when the session is backed by the Django API (not demo data).
  bool get isRemote => ApiSession.isSignedIn;

  void logout() {
    final refresh = ApiSession.refresh;
    if (refresh != null) {
      unawaited(ApiClient().post('/auth/logout/', body: {'refresh': refresh}).then((_) {}, onError: (_) {}));
    }
    unawaited(ApiSession.clear());
    _isAuthenticated = false;
    _phone = '';
    _fullName = '';
    _role = UserRole.customer;
    _adminIssued = false;
    unawaited(SocialSignIn.signOut());
    notifyListeners();
  }
}
