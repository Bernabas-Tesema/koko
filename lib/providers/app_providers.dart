import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../models/user_role.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  String? _promoCode;

  List<CartItem> get items => List.unmodifiable(_items);

  String? get promoCode => _promoCode;

  int get itemCount => _items.fold(0, (sum, i) => sum + i.quantity);

  double get subtotal => _items.fold(0.0, (sum, i) => sum + i.lineTotal);

  double get deliveryFee => _items.isEmpty ? 0 : 25;

  double get tax => _items.isEmpty ? 0 : subtotal * 0.05;

  double get serviceFee => _items.isEmpty ? 0 : 10;

  double get discount {
    if (_items.isEmpty || _promoCode == null) return 0;
    if (_promoCode == 'KOKO10') return subtotal * 0.10;
    if (_promoCode == 'ARBA20') return 20;
    return 0;
  }

  double get total {
    final value = subtotal + deliveryFee + tax + serviceFee - discount;
    return value < 0 ? 0 : value;
  }

  bool applyPromoCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized == 'KOKO10' || normalized == 'ARBA20') {
      _promoCode = normalized;
      notifyListeners();
      return true;
    }
    return false;
  }

  void clearPromoCode() {
    _promoCode = null;
    notifyListeners();
  }

  void addItem(
    FoodItem food, {
    int quantity = 1,
    List<String> addonIds = const [],
    int spicyLevel = 1,
  }) {
    final existingIndex = _items.indexWhere(
      (i) =>
          i.food.id == food.id &&
          i.spicyLevel == spicyLevel &&
          listEquals(i.selectedAddonIds, addonIds),
    );

    if (existingIndex >= 0) {
      _items[existingIndex].quantity += quantity;
    } else {
      _items.add(
        CartItem(
          food: food,
          quantity: quantity,
          selectedAddonIds: List.from(addonIds),
          spicyLevel: spicyLevel,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(int index, int quantity) {
    if (index < 0 || index >= _items.length) return;
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      _items[index].quantity = quantity;
    }
    if (_items.isEmpty) _promoCode = null;
    notifyListeners();
  }

  void removeAt(int index) {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    if (_items.isEmpty) _promoCode = null;
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _promoCode = null;
    notifyListeners();
  }
}

class FavoritesProvider extends ChangeNotifier {
  final Set<String> _foodIds = {};
  final Set<String> _restaurantIds = {};

  Set<String> get foodIds => _foodIds;
  Set<String> get restaurantIds => _restaurantIds;

  bool isFoodFavorite(String id) => _foodIds.contains(id);
  bool isRestaurantFavorite(String id) => _restaurantIds.contains(id);

  void toggleFood(String id) {
    if (_foodIds.contains(id)) {
      _foodIds.remove(id);
    } else {
      _foodIds.add(id);
    }
    notifyListeners();
  }

  void toggleRestaurant(String id) {
    if (_restaurantIds.contains(id)) {
      _restaurantIds.remove(id);
    } else {
      _restaurantIds.add(id);
    }
    notifyListeners();
  }
}

class AuthAccount {
  AuthAccount({
    required this.phone,
    required this.password,
    required this.role,
    required this.fullName,
    this.adminIssued = false,
  });

  final String phone;
  String password;
  final UserRole role;
  String fullName;
  final bool adminIssued;
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  String _phone = '';
  String _fullName = '';
  UserRole _role = UserRole.customer;
  bool _adminIssued = false;

  /// In-memory account directory (mock of backend / admin panel).
  final List<AuthAccount> _accounts = [
    AuthAccount(
      phone: '0913261014',
      password: '12345678',
      role: UserRole.driver,
      fullName: 'KOKO Driver',
      adminIssued: true,
    ),
    AuthAccount(
      phone: '0911000000',
      password: '12345678',
      role: UserRole.businessOwner,
      fullName: 'Secha Kitchen Owner',
    ),
    AuthAccount(
      phone: '0911223344',
      password: '12345678',
      role: UserRole.customer,
      fullName: 'KOKO Customer',
    ),
  ];

  bool get isAuthenticated => _isAuthenticated;
  String get phone => _phone;
  String get email => _phone;
  String get fullName => _fullName;
  UserRole get role => _role;
  bool get isAdminIssuedAccount => _adminIssued;

  static String normalizePhone(String phone) =>
      phone.replaceAll(RegExp(r'[\s+\-]'), '');

  AuthAccount? _findByPhone(String phone) {
    final normalized = normalizePhone(phone);
    for (final account in _accounts) {
      if (normalizePhone(account.phone) == normalized) return account;
    }
    return null;
  }

  /// Login with phone + password only. Role is resolved from the account.
  Future<UserRole> login({
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final account = _findByPhone(phone);
    if (account == null) {
      throw AuthException('No account found for this phone number');
    }
    if (account.password != password) {
      throw AuthException('Incorrect password');
    }

    _phone = account.phone;
    _fullName = account.fullName;
    _role = account.role;
    _adminIssued = account.adminIssued;
    _isAuthenticated = true;
    notifyListeners();
    return account.role;
  }

  Future<void> signup({
    required String phone,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (role == UserRole.driver) {
      throw AuthException(
        'Driver accounts are issued by KOKO admin. Contact support.',
      );
    }
    final existing = _findByPhone(phone);
    if (existing != null) {
      throw AuthException('An account already exists for this phone');
    }

    final account = AuthAccount(
      phone: normalizePhone(phone),
      password: password,
      role: role,
      fullName: name,
    );
    _accounts.add(account);

    _phone = account.phone;
    _fullName = name;
    _role = role;
    _adminIssued = false;
    _isAuthenticated = true;
    notifyListeners();
  }

  void updateProfileName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _fullName = trimmed;
    final account = _findByPhone(_phone);
    if (account != null) account.fullName = trimmed;
    notifyListeners();
  }

  void logout() {
    _isAuthenticated = false;
    _phone = '';
    _fullName = '';
    _role = UserRole.customer;
    _adminIssued = false;
    notifyListeners();
  }
}
