import 'package:flutter/foundation.dart';

import '../models/models.dart';

export 'auth_provider.dart';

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
    if (_promoCode == 'KOKO20') return subtotal * 0.20 > 150 ? 150 : subtotal * 0.20;
    if (_promoCode == 'ARBA20') return 20;
    return 0;
  }

  double get total {
    final value = subtotal + deliveryFee + tax + serviceFee - discount;
    return value < 0 ? 0 : value;
  }

  bool applyPromoCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized == 'KOKO10' || normalized == 'KOKO20' || normalized == 'ARBA20') {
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

  /// Restaurant the basket belongs to (one restaurant per order).
  String? get restaurantId => _items.isEmpty ? null : _items.first.food.restaurantId;

  /// True when adding [food] would start a new basket from another restaurant.
  bool wouldReplace(FoodItem food) => restaurantId != null && restaurantId != food.restaurantId;

  /// Adds [food]. A dish from another restaurant starts a new basket; returns
  /// true when that happened so the UI can tell the customer.
  bool addItem(
    FoodItem food, {
    int quantity = 1,
    List<String> addonIds = const [],
    int spicyLevel = 1,
  }) {
    final replaced = wouldReplace(food);
    if (replaced) {
      _items.clear();
      _promoCode = null;
    }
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
    return replaced;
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
