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

class AuthProvider extends ChangeNotifier {
  bool _isAuthenticated = false;
  String _phone = '';
  String _fullName = '';
  UserRole _role = UserRole.customer;

  bool get isAuthenticated => _isAuthenticated;
  String get phone => _phone;
  String get email => _phone;
  String get fullName => _fullName;
  UserRole get role => _role;

  Future<void> login({
    required String phone,
    required String password,
    required UserRole role,
    String fullName = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _phone = phone;
    _fullName = fullName.isEmpty ? _defaultNameFor(role) : fullName;
    _role = role;
    _isAuthenticated = true;
    notifyListeners();
  }

  Future<void> signup({
    required String phone,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _phone = phone;
    _fullName = name;
    _role = role;
    _isAuthenticated = true;
    notifyListeners();
  }

  void logout() {
    _isAuthenticated = false;
    _phone = '';
    _fullName = '';
    _role = UserRole.customer;
    notifyListeners();
  }

  String _defaultNameFor(UserRole role) {
    switch (role) {
      case UserRole.customer:
        return 'KOKO Customer';
      case UserRole.businessOwner:
        return 'Restaurant Owner';
      case UserRole.driver:
        return 'KOKO Driver';
    }
  }
}
