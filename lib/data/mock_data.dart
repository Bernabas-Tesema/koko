import '../models/models.dart';

class MockData {
  MockData._();

  static const user = UserProfile(
    name: 'Abel Tadesse',
    email: 'abel.tadesse@gmail.com',
    phone: '+251 91 234 5678',
    avatarUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&h=200&fit=crop',
    address: 'Secha, near Arba Minch University',
  );

  static List<FoodCategory> categories = const [
    FoodCategory(
      id: 'ethiopian',
      name: 'Traditional',
      imageUrl:
          'https://images.unsplash.com/photo-1567361808960-dec9cb578362?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'burger',
      name: 'Burger',
      imageUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'seafood',
      name: 'Seafood',
      imageUrl:
          'https://images.unsplash.com/photo-1559339352-11d035aa65de?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'pasta',
      name: 'Pasta',
      imageUrl:
          'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'pizza',
      name: 'Pizza',
      imageUrl:
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'dessert',
      name: 'Bakery',
      imageUrl:
          'https://images.unsplash.com/photo-1551024506-0bccd828d307?w=200&h=200&fit=crop',
    ),
    FoodCategory(
      id: 'breakfast',
      name: 'Coffee',
      imageUrl:
          'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=200&h=200&fit=crop',
    ),
  ];

  static List<Restaurant> restaurants = const [
    Restaurant(
      id: 'r1',
      name: 'Lake View Kitchen',
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=200&h=200&fit=crop',
      cuisine: 'Ethiopian · Seafood',
      rating: 4.8,
      deliveryTimeMin: 25,
      distanceKm: 1.2,
      address: 'Near Lake Chamo, Arba Minch',
      minOrder: 150,
      deliveryFee: 25,
      isOpen: true,
      freeDelivery: false,
    ),
    Restaurant(
      id: 'r2',
      name: 'Secha Burger House',
      imageUrl:
          'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=200&h=200&fit=crop',
      cuisine: 'Burgers · Fast food',
      rating: 4.6,
      deliveryTimeMin: 18,
      distanceKm: 0.8,
      address: 'Secha Main Road, Arba Minch',
      minOrder: 100,
      deliveryFee: 0,
      isOpen: true,
      freeDelivery: true,
    ),
    Restaurant(
      id: 'r3',
      name: 'Nech Sar Pasta',
      imageUrl:
          'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=200&h=200&fit=crop',
      cuisine: 'Italian · Pasta',
      rating: 4.7,
      deliveryTimeMin: 30,
      distanceKm: 2.1,
      address: 'Sikela, Arba Minch',
      minOrder: 180,
      deliveryFee: 30,
      isOpen: true,
      freeDelivery: false,
    ),
    Restaurant(
      id: 'r4',
      name: 'Forty Springs Cafe',
      imageUrl:
          'https://images.unsplash.com/photo-1554118811-1e0d58224f24?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=200&h=200&fit=crop',
      cuisine: 'Cafe · Breakfast',
      rating: 4.5,
      deliveryTimeMin: 20,
      distanceKm: 1.5,
      address: 'Near Forty Springs, Arba Minch',
      minOrder: 80,
      deliveryFee: 0,
      isOpen: false,
      freeDelivery: true,
    ),
    Restaurant(
      id: 'r5',
      name: 'Chamo Fish Grill',
      imageUrl:
          'https://images.unsplash.com/photo-1466978913421-dad2ebd01d17?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=200&h=200&fit=crop',
      cuisine: 'Seafood · Grill',
      rating: 4.9,
      deliveryTimeMin: 28,
      distanceKm: 3.0,
      address: 'Lake Chamo shore, Arba Minch',
      minOrder: 200,
      deliveryFee: 35,
      isOpen: true,
      freeDelivery: false,
    ),
    Restaurant(
      id: 'r6',
      name: 'Sikela Pizza Corner',
      imageUrl:
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&h=500&fit=crop',
      logoUrl:
          'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=200&h=200&fit=crop',
      cuisine: 'Pizza · Italian',
      rating: 4.4,
      deliveryTimeMin: 22,
      distanceKm: 1.0,
      address: 'Sikela Market, Arba Minch',
      minOrder: 120,
      deliveryFee: 0,
      isOpen: true,
      freeDelivery: true,
    ),
  ];

  static List<FoodItem> foods = const [
    FoodItem(
      id: 'f1',
      restaurantId: 'r2',
      name: 'KOKO Special Burger',
      description:
          'Juicy beef patty, cheddar, caramelized onions, and house sauce on a toasted brioche bun.',
      imageUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=600&fit=crop',
      price: 280,
      rating: 4.9,
      deliveryTimeMin: 18,
      category: 'burger',
      mealType: 'popular',
      ingredients: ['Beef patty', 'Cheddar', 'Brioche', 'House sauce', 'Onion'],
      isPopular: true,
      isFastest: true,
      addons: [
        FoodAddon(id: 'a1', name: 'Extra Cheese', price: 35, icon: 'cheese'),
        FoodAddon(id: 'a2', name: 'Extra Sauce', price: 20, icon: 'sauce'),
        FoodAddon(id: 'a3', name: 'Bacon', price: 45, icon: 'bacon'),
      ],
    ),
    FoodItem(
      id: 'f2',
      restaurantId: 'r1',
      name: 'Tibs Special',
      description:
          'Sizzling beef tibs with berbere, rosemary, and injera — a true Arba Minch favorite.',
      imageUrl:
          'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=600&h=600&fit=crop',
      price: 320,
      rating: 4.8,
      deliveryTimeMin: 25,
      category: 'ethiopian',
      mealType: 'lunch',
      ingredients: ['Beef', 'Berbere', 'Rosemary', 'Onion', 'Injera'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a4', name: 'Extra Cheese', price: 25, icon: 'cheese'),
        FoodAddon(id: 'a5', name: 'Extra Sauce', price: 15, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f3',
      restaurantId: 'r5',
      name: 'Chamo Grilled Fish',
      description:
          'Fresh lake fish grilled with lemon, garlic, and local spices. Served with salad.',
      imageUrl:
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=600&h=600&fit=crop',
      price: 450,
      rating: 4.9,
      deliveryTimeMin: 28,
      category: 'seafood',
      mealType: 'dinner',
      ingredients: ['Lake fish', 'Lemon', 'Garlic', 'Local spices', 'Salad'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a6', name: 'Extra Sauce', price: 20, icon: 'sauce'),
        FoodAddon(id: 'a7', name: 'Extra Cheese', price: 30, icon: 'cheese'),
      ],
    ),
    FoodItem(
      id: 'f4',
      restaurantId: 'r3',
      name: 'Creamy Alfredo Pasta',
      description:
          'Fettuccine in rich cream sauce with garlic, parmesan, and fresh herbs.',
      imageUrl:
          'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=600&h=600&fit=crop',
      price: 310,
      rating: 4.7,
      deliveryTimeMin: 30,
      category: 'pasta',
      mealType: 'lunch',
      ingredients: ['Fettuccine', 'Cream', 'Garlic', 'Parmesan', 'Herbs'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a8', name: 'Extra Cheese', price: 40, icon: 'cheese'),
        FoodAddon(id: 'a9', name: 'Extra Sauce', price: 25, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f5',
      restaurantId: 'r2',
      name: 'Crispy Chicken Burger',
      description: 'Crispy fried chicken, coleslaw, pickles, and spicy mayo.',
      imageUrl:
          'https://images.unsplash.com/photo-1606755962773-d324e0a13086?w=600&h=600&fit=crop',
      price: 260,
      rating: 4.6,
      deliveryTimeMin: 15,
      category: 'burger',
      mealType: 'lunch',
      ingredients: ['Chicken', 'Coleslaw', 'Pickles', 'Spicy mayo', 'Bun'],
      isFastest: true,
      addons: [
        FoodAddon(id: 'a1', name: 'Extra Cheese', price: 35, icon: 'cheese'),
        FoodAddon(id: 'a10', name: 'Extra Sauce', price: 20, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f6',
      restaurantId: 'r4',
      name: 'Ful Medames Plate',
      description:
          'Slow-cooked fava beans with olive oil, tomato, onion, and fresh bread.',
      imageUrl:
          'https://images.unsplash.com/photo-1604329760661-e71dc83f8f26?w=600&h=600&fit=crop',
      price: 150,
      rating: 4.5,
      deliveryTimeMin: 20,
      category: 'breakfast',
      mealType: 'breakfast',
      ingredients: ['Fava beans', 'Olive oil', 'Tomato', 'Onion', 'Bread'],
      isFastest: true,
      addons: [
        FoodAddon(id: 'a11', name: 'Extra Sauce', price: 15, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f7',
      restaurantId: 'r4',
      name: 'Chocolate Lava Cake',
      description: 'Warm molten chocolate cake with vanilla ice cream.',
      imageUrl:
          'https://images.unsplash.com/photo-1624353365286-3f8d62daad51?w=600&h=600&fit=crop',
      price: 180,
      rating: 4.8,
      deliveryTimeMin: 22,
      category: 'dessert',
      mealType: 'drinks',
      ingredients: ['Chocolate', 'Flour', 'Butter', 'Vanilla ice cream'],
      isPopular: true,
    ),
    FoodItem(
      id: 'f8',
      restaurantId: 'r3',
      name: 'Margherita Pizza',
      description:
          'Classic tomato, mozzarella, and basil on a thin crispy crust.',
      imageUrl:
          'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=600&h=600&fit=crop',
      price: 340,
      rating: 4.6,
      deliveryTimeMin: 32,
      category: 'pizza',
      mealType: 'dinner',
      ingredients: ['Tomato', 'Mozzarella', 'Basil', 'Olive oil', 'Dough'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a12', name: 'Extra Cheese', price: 45, icon: 'cheese'),
        FoodAddon(id: 'a13', name: 'Extra Sauce', price: 20, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f9',
      restaurantId: 'r1',
      name: 'Doro Wat',
      description:
          'Spicy chicken stew with berbere, hard-boiled egg, and injera.',
      imageUrl:
          'https://images.unsplash.com/photo-1596797038530-2c107229654b?w=600&h=600&fit=crop',
      price: 380,
      rating: 4.9,
      deliveryTimeMin: 35,
      category: 'ethiopian',
      mealType: 'dinner',
      ingredients: ['Chicken', 'Berbere', 'Egg', 'Onion', 'Injera'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a14', name: 'Extra Sauce', price: 15, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f10',
      restaurantId: 'r5',
      name: 'Shrimp Skewers',
      description:
          'Grilled shrimp skewers with chili-lime marinade and vegetable sides.',
      imageUrl:
          'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=600&h=600&fit=crop',
      price: 420,
      rating: 4.7,
      deliveryTimeMin: 26,
      category: 'seafood',
      mealType: 'popular',
      ingredients: ['Shrimp', 'Chili', 'Lime', 'Vegetables'],
      isFastest: true,
      addons: [
        FoodAddon(id: 'a15', name: 'Extra Sauce', price: 20, icon: 'sauce'),
      ],
    ),
    FoodItem(
      id: 'f11',
      restaurantId: 'r4',
      name: 'Ethiopian Coffee',
      description: 'Freshly roasted buna served with popcorn.',
      imageUrl:
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=600&h=600&fit=crop',
      price: 80,
      rating: 4.8,
      deliveryTimeMin: 15,
      category: 'breakfast',
      mealType: 'drinks',
      ingredients: ['Coffee beans', 'Water', 'Popcorn'],
      isPopular: true,
    ),
    FoodItem(
      id: 'f12',
      restaurantId: 'r2',
      name: 'Morning Egg Sandwich',
      description: 'Soft scrambled eggs, cheese, and tomato on toasted bread.',
      imageUrl:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=600&h=600&fit=crop',
      price: 140,
      rating: 4.4,
      deliveryTimeMin: 12,
      category: 'burger',
      mealType: 'breakfast',
      ingredients: ['Eggs', 'Cheese', 'Tomato', 'Bread'],
      addons: [
        FoodAddon(id: 'a1', name: 'Extra Cheese', price: 35, icon: 'cheese'),
      ],
    ),
    FoodItem(
      id: 'f13',
      restaurantId: 'r6',
      name: 'Pepperoni Pizza',
      description: 'Loaded pepperoni, mozzarella, and tomato sauce on a wood-fired crust.',
      imageUrl: 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=600&h=600&fit=crop',
      price: 390,
      rating: 4.7,
      deliveryTimeMin: 24,
      category: 'pizza',
      mealType: 'dinner',
      ingredients: ['Pepperoni', 'Mozzarella', 'Tomato', 'Dough'],
      isPopular: true,
      addons: [
        FoodAddon(id: 'a12', name: 'Extra Cheese', price: 45, icon: 'cheese'),
      ],
    ),
    FoodItem(
      id: 'f14',
      restaurantId: 'r6',
      name: 'Garden Veggie Pizza',
      description: 'Peppers, mushrooms, olives, and onion on a crispy base.',
      imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=600&h=600&fit=crop',
      price: 360,
      rating: 4.5,
      deliveryTimeMin: 26,
      category: 'pizza',
      mealType: 'lunch',
      ingredients: ['Peppers', 'Mushroom', 'Olives', 'Onion', 'Mozzarella'],
      isFastest: true,
    ),
    FoodItem(
      id: 'f15',
      restaurantId: 'r1',
      name: 'Kitfo',
      description: 'Minced beef seasoned with mitmita and niter kibbeh, served with injera.',
      imageUrl: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=600&h=600&fit=crop',
      price: 420,
      rating: 4.8,
      deliveryTimeMin: 30,
      category: 'ethiopian',
      mealType: 'dinner',
      ingredients: ['Beef', 'Mitmita', 'Niter kibbeh', 'Injera'],
      isPopular: true,
    ),
    FoodItem(
      id: 'f16',
      restaurantId: 'r1',
      name: 'Beyaynetu',
      description: 'A colorful injera platter of lentils, greens, and vegetable wots.',
      imageUrl: 'https://images.unsplash.com/photo-1567361808960-dec9cb578362?w=600&h=600&fit=crop',
      price: 240,
      rating: 4.7,
      deliveryTimeMin: 28,
      category: 'ethiopian',
      mealType: 'lunch',
      ingredients: ['Injera', 'Lentils', 'Greens', 'Vegetables'],
      isPopular: true,
    ),
    FoodItem(
      id: 'f17',
      restaurantId: 'r5',
      name: 'Fried Lake Fish',
      description: 'Crispy whole lake fish with lime, onion, and a hot dip.',
      imageUrl: 'https://images.unsplash.com/photo-1559339352-11d035aa65de?w=600&h=600&fit=crop',
      price: 390,
      rating: 4.6,
      deliveryTimeMin: 27,
      category: 'seafood',
      mealType: 'dinner',
      ingredients: ['Lake fish', 'Lime', 'Onion', 'Chili'],
    ),
    FoodItem(
      id: 'f18',
      restaurantId: 'r4',
      name: 'Macchiato',
      description: 'Strong buna with a thick layer of steamed milk.',
      imageUrl: 'https://images.unsplash.com/photo-1485808191679-5f86510681a2?w=600&h=600&fit=crop',
      price: 70,
      rating: 4.6,
      deliveryTimeMin: 12,
      category: 'breakfast',
      mealType: 'drinks',
      ingredients: ['Espresso', 'Steamed milk'],
      isFastest: true,
    ),
    FoodItem(
      id: 'f19',
      restaurantId: 'r4',
      name: 'Cinnamon Roll',
      description: 'Soft baked roll with cinnamon sugar and a light glaze.',
      imageUrl: 'https://images.unsplash.com/photo-1509365465985-25d11c17e812?w=600&h=600&fit=crop',
      price: 120,
      rating: 4.5,
      deliveryTimeMin: 18,
      category: 'dessert',
      mealType: 'breakfast',
      ingredients: ['Dough', 'Cinnamon', 'Sugar', 'Butter'],
    ),
    FoodItem(
      id: 'f20',
      restaurantId: 'r2',
      name: 'Double Cheese Burger',
      description: 'Two beef patties, double cheddar, pickles, and toasted bun.',
      imageUrl: 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=600&h=600&fit=crop',
      price: 320,
      rating: 4.7,
      deliveryTimeMin: 16,
      category: 'burger',
      mealType: 'popular',
      ingredients: ['Beef', 'Cheddar', 'Pickles', 'Bun'],
      isPopular: true,
      isFastest: true,
    ),
  ];

  static const searchChips = [
    'burger',
    'tibs',
    'fish',
    'pizza',
    'vegetarian',
    'healthy',
    'breakfast',
  ];

  static const popularSearches = [
    'Pizza',
    'Burger',
    'Tibs',
    'Fish',
    'Coffee',
    'Injera',
  ];

  static const recentSearches = [
    'Lake View',
    'Doro Wat',
    'Free delivery',
  ];

  static List<FoodItem> foodsByRestaurant(String restaurantId) =>
      foods.where((f) => f.restaurantId == restaurantId).toList();

  static List<FoodItem> foodsByRestaurantAndMeal(
    String restaurantId,
    String mealType,
  ) {
    final items = foodsByRestaurant(restaurantId);
    if (mealType == 'popular') {
      final popular = items.where((f) => f.isPopular || f.mealType == 'popular');
      return popular.isEmpty ? items : popular.toList();
    }
    return items.where((f) => f.mealType == mealType).toList();
  }

  static List<FoodItem> get popularFoods =>
      foods.where((f) => f.isPopular).toList();

  static List<FoodItem> get fastestFoods =>
      foods.where((f) => f.isFastest).toList();

  static FoodItem? foodById(String id) {
    try {
      return foods.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }

  static Restaurant? restaurantById(String id) {
    try {
      return restaurants.firstWhere((r) => r.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<FoodItem> foodsInCategory(FoodCategory category) {
    return foods.where((f) => f.category == category.id).toList();
  }

  static List<FoodItem> searchFoods(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return foods;
    final categoryIds = categories
        .where(
          (c) => c.name.toLowerCase().contains(q) || c.id.toLowerCase().contains(q),
        )
        .map((c) => c.id)
        .toSet();
    return foods
        .where(
          (f) =>
              f.name.toLowerCase().contains(q) ||
              f.description.toLowerCase().contains(q) ||
              f.category.toLowerCase().contains(q) ||
              categoryIds.contains(f.category),
        )
        .toList();
  }

  static List<Restaurant> searchRestaurants(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return restaurants;
    return restaurants
        .where(
          (r) =>
              r.name.toLowerCase().contains(q) ||
              r.cuisine.toLowerCase().contains(q) ||
              r.address.toLowerCase().contains(q),
        )
        .toList();
  }
}
