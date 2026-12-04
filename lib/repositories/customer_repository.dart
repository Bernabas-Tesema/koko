import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import '../models/models.dart';

/// Customer-side calls to the Django API: catalog, cart, checkout, orders.
class CustomerRepository {
  CustomerRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  static List _results(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['results'] is List) return data['results'] as List;
    return const [];
  }

  static double _d(dynamic v, [double fallback = 0]) =>
      v == null ? fallback : double.tryParse(v.toString()) ?? fallback;

  /// Turns `/media/...` into an absolute URL on the API host.
  static String media(dynamic path, {String fallback = ''}) {
    final p = path?.toString() ?? '';
    if (p.isEmpty) return fallback;
    if (p.startsWith('http')) return p;
    final api = Uri.parse(ApiConfig.baseUrl);
    return api.replace(path: p.startsWith('/') ? p : '/$p', query: null).toString();
  }

  static const _foodFallbacks = [
    'https://images.unsplash.com/photo-1567361808960-dec9cb578362?w=600&h=600&fit=crop',
    'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=600&fit=crop',
    'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=600&h=600&fit=crop',
    'https://images.unsplash.com/photo-1559339352-11d035aa65de?w=600&h=600&fit=crop',
    'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=600&h=600&fit=crop',
    'https://images.unsplash.com/photo-1551024506-0bccd828d307?w=600&h=600&fit=crop',
  ];

  static const _coverFallbacks = [
    'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=900&h=500&fit=crop',
    'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?w=900&h=500&fit=crop',
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=900&h=500&fit=crop',
    'https://images.unsplash.com/photo-1552566626-52f8b828add9?w=900&h=500&fit=crop',
  ];

  static String _pick(List<String> list, String seed) =>
      list[seed.codeUnits.fold<int>(0, (a, b) => a + b) % list.length];

  // ---------------------------------------------------------------- catalog

  Future<List<FoodCategory>> categories() async {
    final data = await _api.get('/categories/', query: {'page_size': '100'});
    return _results(data).map((c) {
      final m = c as Map;
      final id = '${m['id']}';
      return FoodCategory(
        id: id,
        name: '${m['name'] ?? ''}',
        nameAm: m['name_am']?.toString(),
        imageUrl: media(m['icon'], fallback: _pick(_foodFallbacks, id)),
      );
    }).toList();
  }

  Future<List<Restaurant>> restaurants() async {
    final data = await _api.get('/restaurants/', query: {'page_size': '100'});
    return _results(data).map((r) => restaurantFromJson(r as Map)).toList();
  }

  static Restaurant restaurantFromJson(Map m) {
    final id = '${m['id']}';
    final prep = (m['avg_prep_time_minutes'] as num?)?.toInt() ?? 20;
    return Restaurant(
      id: id,
      name: '${m['name'] ?? ''}',
      imageUrl: media(m['cover_image'], fallback: _pick(_coverFallbacks, id)),
      logoUrl: m['logo'] == null ? null : media(m['logo']),
      cuisine: '${m['description'] ?? ''}'.split('.').first,
      rating: _d(m['rating'], 4.5),
      deliveryTimeMin: prep + 10,
      distanceKm: _d(m['distance_km'], 1.5),
      address: '${m['address'] ?? ''}',
      minOrder: _d(m['min_order_amount'], 0),
      deliveryFee: _d(m['delivery_fee'], 25),
      isOpen: m['is_open'] != false,
      phone: m['phone']?.toString(),
      latitude: _d(m['latitude']),
      longitude: _d(m['longitude']),
      isFeatured: m['is_featured'] == true,
    );
  }

  Future<List<FoodItem>> foods() async {
    final all = <FoodItem>[];
    String? page = '1';
    while (page != null) {
      final data = await _api.get('/foods/', query: {'page_size': '100', 'page': page});
      all.addAll(_results(data).map((f) => foodFromJson(f as Map)));
      page = data is Map && data['next'] != null ? '${int.parse(page) + 1}' : null;
      if (all.length > 1000) break;
    }
    return all;
  }

  static FoodItem foodFromJson(Map m) {
    final id = '${m['id']}';
    final images = (m['images'] as List?) ?? const [];
    final primary = images.cast<Map>().firstWhere(
          (i) => i['is_primary'] == true,
          orElse: () => images.isEmpty ? <String, dynamic>{} : images.first as Map,
        );
    final extras = ((m['extras'] as List?) ?? const [])
        .cast<Map>()
        .where((e) => e['is_available'] != false)
        .map((e) => FoodAddon(id: '${e['id']}', name: '${e['name']}', price: _d(e['price']), icon: 'sauce'))
        .toList();
    final ingredients = m['ingredients'];
    return FoodItem(
      id: id,
      restaurantId: '${m['restaurant']}',
      name: '${m['name'] ?? ''}',
      description: '${m['description'] ?? ''}',
      imageUrl: media(primary['image'], fallback: _pick(_foodFallbacks, id)),
      price: _d(m['effective_price'] ?? m['price']),
      originalPrice: m['discount_price'] != null ? _d(m['price']) : null,
      rating: _d(m['rating'], 4.6),
      deliveryTimeMin: ((m['preparation_time'] as num?)?.toInt() ?? 15) + 10,
      category: '${m['category'] ?? ''}',
      mealType: m['is_popular'] == true ? 'popular' : 'all',
      ingredients: ingredients is List
          ? ingredients.map((e) => '$e').toList()
          : '${ingredients ?? ''}'.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      isPopular: m['is_popular'] == true,
      isFastest: ((m['preparation_time'] as num?)?.toInt() ?? 30) <= 12,
      addons: extras,
      isAvailable: m['is_available'] != false && (m['stock'] == null || (m['stock'] as num) > 0),
    );
  }

  // ------------------------------------------------------------------- cart

  /// Mirrors the local cart into the server cart (the server is the source of
  /// truth for prices) and returns the server pricing breakdown.
  Future<Map<String, dynamic>> syncCart(List<CartItem> items, {String? coupon}) async {
    await _api.post('/cart/clear/');
    dynamic cart;
    for (final item in items) {
      cart = await _api.post('/cart/items/', body: {
        'food_id': item.food.id,
        'quantity': item.quantity,
        'customizations': {
          if (item.selectedAddonIds.isNotEmpty) 'extras': item.selectedAddonIds,
          'spicy_level': item.spicyLevel,
        },
      });
    }
    if (coupon != null && coupon.isNotEmpty) {
      cart = await _api.post('/cart/apply-coupon/', body: {'code': coupon});
    }
    return (cart as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<Map<String, dynamic>> calculate({double? lat, double? lng}) async {
    final data = await _api.get('/cart/calculate/', query: {
      if (lat != null) 'lat': '$lat',
      if (lng != null) 'lng': '$lng',
    });
    return (data as Map).cast<String, dynamic>();
  }

  // -------------------------------------------------------------- addresses

  Future<List<Map<String, dynamic>>> addresses() async {
    final data = await _api.get('/customers/addresses/');
    return _results(data).map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> addAddress({
    required String line,
    String label = 'home',
    String landmark = '',
    double? lat,
    double? lng,
    bool isDefault = true,
  }) async {
    final data = await _api.post('/customers/addresses/', body: {
      'label': label,
      'address_line': line,
      'landmark': landmark,
      'latitude': lat?.toStringAsFixed(6),
      'longitude': lng?.toStringAsFixed(6),
      'is_default': isDefault,
    });
    return (data as Map).cast<String, dynamic>();
  }

  // ----------------------------------------------------------------- orders

  Future<Map<String, dynamic>> checkout({
    required String paymentMethod,
    String? addressId,
    String notes = '',
    double? lat,
    double? lng,
  }) async {
    final data = await _api.post('/orders/checkout/', body: {
      'payment_method': paymentMethod,
      'address_id': addressId,
      'notes': notes,
      'lat': lat,
      'lng': lng,
    });
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> order(String id) async =>
      ((await _api.get('/orders/$id/')) as Map).cast<String, dynamic>();

  Future<List<Map<String, dynamic>>> orders() async {
    final data = await _api.get('/orders/', query: {'page_size': '50'});
    return _results(data).map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> verifyPayment(String orderId) async =>
      ((await _api.post('/payments/orders/$orderId/verify/')) as Map).cast<String, dynamic>();

  Future<Map<String, dynamic>> retryPayment(String orderId) async =>
      ((await _api.post('/payments/orders/$orderId/retry/')) as Map).cast<String, dynamic>();

  Future<void> cancel(String orderId, {String reason = ''}) =>
      _api.post('/orders/$orderId/cancel/', body: {'reason': reason});

  Future<void> reorder(String orderId) => _api.post('/orders/$orderId/reorder/');

  Future<void> setLanguage(String lang) => _api.post('/auth/language/', body: {'language': lang});
}
