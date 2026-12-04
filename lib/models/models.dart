class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.nameAm,
  });

  final String id;
  final String name;
  final String imageUrl;
  final String? nameAm;
}

class FoodItem {
  const FoodItem({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.rating,
    required this.deliveryTimeMin,
    required this.category,
    this.mealType = 'popular',
    this.ingredients = const [],
    this.isPopular = false,
    this.isFastest = false,
    this.addons = const [],
    this.originalPrice,
    this.isAvailable = true,
  });

  /// Price before discount, when the restaurant runs a deal.
  final double? originalPrice;
  final bool isAvailable;

  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final String imageUrl;
  final double price;
  final double rating;
  final int deliveryTimeMin;
  final String category;
  final String mealType;
  final List<String> ingredients;
  final bool isPopular;
  final bool isFastest;
  final List<FoodAddon> addons;
}

class FoodAddon {
  const FoodAddon({
    required this.id,
    required this.name,
    required this.price,
    required this.icon,
  });

  final String id;
  final String name;
  final double price;
  final String icon;
}

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.cuisine,
    required this.rating,
    required this.deliveryTimeMin,
    required this.distanceKm,
    required this.address,
    this.logoUrl,
    this.minOrder = 100,
    this.deliveryFee = 25,
    this.isOpen = true,
    this.freeDelivery = false,
    this.isFavorite = false,
    this.phone,
    this.latitude = 0,
    this.longitude = 0,
    this.isFeatured = false,
  });

  final String? phone;
  final double latitude;
  final double longitude;
  final bool isFeatured;

  final String id;
  final String name;
  final String imageUrl;
  final String? logoUrl;
  final String cuisine;
  final double rating;
  final int deliveryTimeMin;
  final double distanceKm;
  final String address;
  final double minOrder;
  final double deliveryFee;
  final bool isOpen;
  final bool freeDelivery;
  final bool isFavorite;
}

class CartItem {
  CartItem({
    required this.food,
    this.quantity = 1,
    this.selectedAddonIds = const [],
    this.spicyLevel = 1,
  });

  final FoodItem food;
  int quantity;
  final List<String> selectedAddonIds;
  final int spicyLevel;

  double get addonsTotal {
    return food.addons
        .where((a) => selectedAddonIds.contains(a.id))
        .fold(0.0, (sum, a) => sum + a.price);
  }

  double get lineTotal => (food.price + addonsTotal) * quantity;
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.avatarUrl,
    required this.address,
  });

  final String name;
  final String email;
  final String phone;
  final String avatarUrl;
  final String address;
}
