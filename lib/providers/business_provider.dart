import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/mock_data.dart';
import '../models/models.dart';

enum ApprovalStatus { none, pending, approved, rejected }

enum BusinessOrderStatus { neu, preparing, ready, outForDelivery, history }

enum BusinessOrderHistoryKind { completed, rejected, cancelled }

class BusinessReview {
  BusinessReview({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.foodName,
    this.reply,
  });

  final String id;
  final String customerName;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String? foodName;
  String? reply;
}

class BusinessPromotion {
  BusinessPromotion({
    required this.id,
    required this.title,
    required this.code,
    required this.discountLabel,
    required this.active,
  });

  final String id;
  String title;
  String code;
  String discountLabel;
  bool active;
}

class BusinessOrder {
  BusinessOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.itemsSummary,
    required this.total,
    required this.placedAt,
    required this.status,
    this.historyKind,
    this.driverNote,
    this.driverName,
    this.itemCount = 1,
    this.prepMinutes = 20,
    this.restaurantLatLng = const LatLng(6.0267, 37.5565),
    this.customerLatLng = const LatLng(6.0368, 37.5482),
    this.driverLatLng,
    List<String>? timeline,
  }) : timeline = timeline ?? [];

  final String id;
  final String orderNumber;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String itemsSummary;
  final double total;
  final DateTime placedAt;
  BusinessOrderStatus status;
  BusinessOrderHistoryKind? historyKind;
  String? driverNote;
  String? driverName;
  final int itemCount;
  final int prepMinutes;
  final LatLng restaurantLatLng;
  final LatLng customerLatLng;
  LatLng? driverLatLng;
  final List<String> timeline;

  String get statusLabel {
    switch (status) {
      case BusinessOrderStatus.neu:
        return 'New';
      case BusinessOrderStatus.preparing:
        return 'Preparing';
      case BusinessOrderStatus.ready:
        return 'Ready';
      case BusinessOrderStatus.outForDelivery:
        return 'On the way';
      case BusinessOrderStatus.history:
        switch (historyKind) {
          case BusinessOrderHistoryKind.rejected:
            return 'Rejected';
          case BusinessOrderHistoryKind.cancelled:
            return 'Cancelled';
          case BusinessOrderHistoryKind.completed:
          case null:
            return 'Delivered';
        }
    }
  }
}

class BusinessMenuItem {
  BusinessMenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.category,
    this.discountPrice,
    this.stock = 25,
    this.isAvailable = true,
    this.isPopular = false,
    this.prepMinutes = 15,
  });

  factory BusinessMenuItem.fromFood(FoodItem food, {int stock = 25}) {
    return BusinessMenuItem(
      id: food.id,
      name: food.name,
      description: food.description,
      imageUrl: food.imageUrl,
      price: food.price,
      category: food.category,
      stock: stock,
      isAvailable: true,
      isPopular: food.isPopular,
      prepMinutes: food.deliveryTimeMin.clamp(10, 45),
    );
  }

  final String id;
  String name;
  String description;
  String imageUrl;
  double price;
  double? discountPrice;
  String category;
  int stock;
  bool isAvailable;
  bool isPopular;
  int prepMinutes;
}

class WorkingHour {
  WorkingHour({
    required this.day,
    required this.openTime,
    required this.closeTime,
    this.isClosed = false,
  });

  final String day;
  String openTime;
  String closeTime;
  bool isClosed;
}

class BusinessProvider extends ChangeNotifier {
  ApprovalStatus approvalStatus = ApprovalStatus.none;
  bool _isOpen = true;
  bool pauseNewOrders = false;
  int defaultPrepMinutes = 20;
  double walletBalance = 12840;
  double rating = 4.7;
  int ratingCount = 128;

  String restaurantName = 'Secha Kitchen';
  String ownerName = 'Restaurant Owner';
  String description =
      'Fresh Ethiopian & fast favorites from Secha. Open for delivery across Arba Minch.';
  String phone = '+251 91 555 0101';
  String address = 'Secha Main Road, Arba Minch';
  String businessType = 'Restaurant';
  String tinNumber = '';
  String businessLicenseDoc = '';
  String tradeLicenseDoc = '';
  String ownerIdDoc = '';
  String healthCertificateDoc = '';
  List<String> get uploadedDocuments => [
        if (businessLicenseDoc.isNotEmpty) 'Business license: $businessLicenseDoc',
        if (tradeLicenseDoc.isNotEmpty) 'Trade license: $tradeLicenseDoc',
        if (ownerIdDoc.isNotEmpty) 'Owner ID: $ownerIdDoc',
        if (healthCertificateDoc.isNotEmpty) 'Health certificate: $healthCertificateDoc',
      ];
  double deliveryRadiusKm = 4.5;
  double minOrder = 100;

  final List<WorkingHour> workingHours = [
    WorkingHour(day: 'Monday', openTime: '09:00', closeTime: '22:00'),
    WorkingHour(day: 'Tuesday', openTime: '09:00', closeTime: '22:00'),
    WorkingHour(day: 'Wednesday', openTime: '09:00', closeTime: '22:00'),
    WorkingHour(day: 'Thursday', openTime: '09:00', closeTime: '22:00'),
    WorkingHour(day: 'Friday', openTime: '09:00', closeTime: '23:00'),
    WorkingHour(day: 'Saturday', openTime: '10:00', closeTime: '23:00'),
    WorkingHour(day: 'Sunday', openTime: '10:00', closeTime: '21:00'),
  ];

  late final List<BusinessMenuItem> _menu;
  late final List<BusinessOrder> _orders;
  late final List<BusinessReview> _reviews;
  late final List<BusinessPromotion> _promotions;

  static final Set<String> _approvedPhones = {'0911000000', '0979858938'};
  static final Set<String> _pendingPhones = <String>{};
  static final Set<String> _rejectedPhones = <String>{};

  BusinessProvider() {
    _menu = MockData.foods
        .map((f) => BusinessMenuItem.fromFood(f, stock: 18 + (f.id.hashCode % 20).abs()))
        .toList();

    final now = DateTime.now();
    _orders = [
      BusinessOrder(
        id: 'bo1',
        orderNumber: '#1042',
        customerName: 'Abel Tadesse',
        customerPhone: '0911223344',
        deliveryAddress: 'Secha, near bus station',
        itemsSummary: 'KOKO Special Burger ×2, Crispy Chicken Burger',
        total: 820,
        placedAt: now.subtract(const Duration(minutes: 4)),
        status: BusinessOrderStatus.neu,
        itemCount: 3,
        timeline: ['Order placed · just now'],
      ),
      BusinessOrder(
        id: 'bo2',
        orderNumber: '#1041',
        customerName: 'Hanna Bekele',
        customerPhone: '0911334455',
        deliveryAddress: 'Sikela Market area',
        itemsSummary: 'Morning Egg Sandwich ×2',
        total: 280,
        placedAt: now.subtract(const Duration(minutes: 12)),
        status: BusinessOrderStatus.neu,
        itemCount: 2,
        timeline: ['Order placed · 12 min ago'],
      ),
      BusinessOrder(
        id: 'bo3',
        orderNumber: '#1040',
        customerName: 'Dawit Lemma',
        customerPhone: '0911445566',
        deliveryAddress: 'Arba Minch University gate',
        itemsSummary: 'Tibs Special, Ethiopian Coffee',
        total: 400,
        placedAt: now.subtract(const Duration(minutes: 28)),
        status: BusinessOrderStatus.preparing,
        itemCount: 2,
        timeline: ['Order placed', 'Accepted by restaurant', 'Preparing'],
      ),
      BusinessOrder(
        id: 'bo5',
        orderNumber: '#1038',
        customerName: 'Yonas Hailu',
        customerPhone: '0911667788',
        deliveryAddress: 'Nech Sar lodge road',
        itemsSummary: 'KOKO Special Burger',
        total: 280,
        placedAt: now.subtract(const Duration(hours: 1, minutes: 5)),
        status: BusinessOrderStatus.ready,
        driverNote: 'Driver assigned · ETA 8 min',
        driverName: 'Kebede M.',
        itemCount: 1,
        timeline: ['Order placed', 'Accepted', 'Preparing', 'Ready for pickup'],
      ),
      BusinessOrder(
        id: 'bo8',
        orderNumber: '#1037',
        customerName: 'Liya Girma',
        customerPhone: '0911778899',
        deliveryAddress: 'Downtown Arba Minch',
        itemsSummary: 'Margherita Pizza',
        total: 350,
        placedAt: now.subtract(const Duration(hours: 1, minutes: 40)),
        status: BusinessOrderStatus.outForDelivery,
        driverName: 'Samson T.',
        driverNote: 'On the way · 1.2 km away',
        itemCount: 1,
        driverLatLng: const LatLng(6.0310, 37.5520),
        timeline: [
          'Order placed',
          'Accepted',
          'Preparing',
          'Ready',
          'Picked up by driver',
          'On the way to customer',
        ],
      ),
      BusinessOrder(
        id: 'bo6',
        orderNumber: '#1035',
        customerName: 'Meron Assefa',
        customerPhone: '0911889900',
        deliveryAddress: 'Chamo lakeside',
        itemsSummary: 'Margherita Pizza, Chocolate Lava Cake',
        total: 520,
        placedAt: now.subtract(const Duration(hours: 3)),
        status: BusinessOrderStatus.history,
        historyKind: BusinessOrderHistoryKind.completed,
        itemCount: 2,
        timeline: ['Delivered · customer rated 5★'],
      ),
    ];

    _reviews = [
      BusinessReview(
        id: 'r1',
        customerName: 'Meron Assefa',
        rating: 5,
        comment: 'Food arrived hot and packing was clean. Love the burger!',
        createdAt: now.subtract(const Duration(hours: 2)),
        foodName: 'KOKO Special Burger',
      ),
      BusinessReview(
        id: 'r2',
        customerName: 'Abel Tadesse',
        rating: 4,
        comment: 'Great taste. Delivery was a bit slow at lunch peak.',
        createdAt: now.subtract(const Duration(days: 1)),
        foodName: 'Tibs Special',
        reply: 'Thanks Abel — we added more kitchen staff for lunch.',
      ),
      BusinessReview(
        id: 'r3',
        customerName: 'Hanna Bekele',
        rating: 5,
        comment: 'Best breakfast in Secha. Will order again.',
        createdAt: now.subtract(const Duration(days: 2)),
        foodName: 'Morning Egg Sandwich',
      ),
      BusinessReview(
        id: 'r4',
        customerName: 'Dawit Lemma',
        rating: 3,
        comment: 'Coffee was good but fries were cold.',
        createdAt: now.subtract(const Duration(days: 3)),
        foodName: 'Ethiopian Coffee',
      ),
    ];

    _promotions = [
      BusinessPromotion(
        id: 'p1',
        title: 'Lunch deal',
        code: 'SECHA10',
        discountLabel: '10% off',
        active: true,
      ),
      BusinessPromotion(
        id: 'p2',
        title: 'Free delivery weekend',
        code: 'FREEDEL',
        discountLabel: 'Free delivery',
        active: false,
      ),
    ];
  }

  bool get isOpen => _isOpen && !pauseNewOrders;
  bool get storeOpen => _isOpen;

  List<BusinessMenuItem> get menu => List.unmodifiable(_menu);
  List<BusinessOrder> get orders => List.unmodifiable(_orders);
  List<BusinessReview> get reviews => List.unmodifiable(_reviews);
  List<BusinessPromotion> get promotions => List.unmodifiable(_promotions);

  List<BusinessOrder> ordersByStatus(BusinessOrderStatus status) =>
      _orders.where((o) => o.status == status).toList();

  List<BusinessOrder> get pendingOrders => ordersByStatus(BusinessOrderStatus.neu);

  List<BusinessOrder> get liveOrders => _orders
      .where((o) =>
          o.status == BusinessOrderStatus.preparing ||
          o.status == BusinessOrderStatus.ready ||
          o.status == BusinessOrderStatus.outForDelivery)
      .toList();

  int get todayOrdersCount => _orders.length;

  double get todayRevenue {
    return _orders
        .where((o) =>
            o.status != BusinessOrderStatus.neu &&
            !(o.status == BusinessOrderStatus.history &&
                o.historyKind != BusinessOrderHistoryKind.completed))
        .fold(0.0, (sum, o) => sum + o.total);
  }

  int get avgPrepMinutes => defaultPrepMinutes;

  int get completedCount => _orders
      .where((o) =>
          o.status == BusinessOrderStatus.history &&
          o.historyKind == BusinessOrderHistoryKind.completed)
      .length;

  int get cancelledCount => _orders
      .where((o) =>
          o.status == BusinessOrderStatus.history &&
          (o.historyKind == BusinessOrderHistoryKind.cancelled ||
              o.historyKind == BusinessOrderHistoryKind.rejected))
      .length;

  double get averageReviewRating {
    if (_reviews.isEmpty) return rating;
    return _reviews.map((r) => r.rating).reduce((a, b) => a + b) / _reviews.length;
  }

  List<MapEntry<String, int>> get topFoods {
    final counts = <String, int>{
      'KOKO Special Burger': 42,
      'Crispy Chicken Burger': 31,
      'Tibs Special': 28,
      'Morning Egg Sandwich': 19,
      'Ethiopian Coffee': 16,
    };
    return counts.entries.toList();
  }

  void syncApprovalForPhone(String phone) {
    final normalized = phone.replaceAll(RegExp(r'\s+'), '');
    if (_approvedPhones.contains(normalized) || normalized.contains('0000')) {
      approvalStatus = ApprovalStatus.approved;
    } else if (_rejectedPhones.contains(normalized)) {
      approvalStatus = ApprovalStatus.rejected;
    } else if (_pendingPhones.contains(normalized)) {
      approvalStatus = ApprovalStatus.pending;
    } else {
      approvalStatus = ApprovalStatus.approved;
    }
    notifyListeners();
  }

  void registerBusiness({
    required String phone,
    required String ownerName,
    required String restaurantName,
    required String address,
    required String tin,
    required String businessLicenseDoc,
    required String tradeLicenseDoc,
    required String ownerIdDoc,
    String businessType = 'Restaurant',
    String healthCertificateDoc = '',
  }) {
    final normalized = phone.replaceAll(RegExp(r'\s+'), '');
    this.ownerName = ownerName;
    this.restaurantName = restaurantName;
    this.address = address;
    this.phone = phone;
    this.businessType = businessType;
    tinNumber = tin.trim();
    this.businessLicenseDoc = businessLicenseDoc;
    this.tradeLicenseDoc = tradeLicenseDoc;
    this.ownerIdDoc = ownerIdDoc;
    this.healthCertificateDoc = healthCertificateDoc;
    _pendingPhones.add(normalized);
    _approvedPhones.remove(normalized);
    approvalStatus = ApprovalStatus.pending;
    notifyListeners();
  }

  void approveByAdmin([String? phone]) {
    final normalized = (phone ?? this.phone).replaceAll(RegExp(r'\s+'), '');
    _pendingPhones.remove(normalized);
    _rejectedPhones.remove(normalized);
    _approvedPhones.add(normalized);
    approvalStatus = ApprovalStatus.approved;
    notifyListeners();
  }

  void rejectByAdmin([String? phone]) {
    final normalized = (phone ?? this.phone).replaceAll(RegExp(r'\s+'), '');
    _pendingPhones.remove(normalized);
    _approvedPhones.remove(normalized);
    _rejectedPhones.add(normalized);
    approvalStatus = ApprovalStatus.rejected;
    notifyListeners();
  }

  void toggleOpen() {
    _isOpen = !_isOpen;
    notifyListeners();
  }

  void setOpen(bool value) {
    _isOpen = value;
    notifyListeners();
  }

  void setPauseNewOrders(bool value) {
    pauseNewOrders = value;
    notifyListeners();
  }

  void setDefaultPrepMinutes(int minutes) {
    defaultPrepMinutes = minutes.clamp(5, 90);
    notifyListeners();
  }

  void acceptOrder(String id) {
    final order = _findOrder(id);
    if (order == null || order.status != BusinessOrderStatus.neu) return;
    order.status = BusinessOrderStatus.preparing;
    order.timeline.add('Accepted by restaurant');
    order.timeline.add('Preparing');
    notifyListeners();
  }

  void rejectOrder(String id) {
    final order = _findOrder(id);
    if (order == null || order.status != BusinessOrderStatus.neu) return;
    order.status = BusinessOrderStatus.history;
    order.historyKind = BusinessOrderHistoryKind.rejected;
    order.timeline.add('Rejected by restaurant');
    notifyListeners();
  }

  void markReady(String id) {
    final order = _findOrder(id);
    if (order == null || order.status != BusinessOrderStatus.preparing) return;
    order.status = BusinessOrderStatus.ready;
    order.driverNote ??= 'Waiting for driver pickup';
    order.timeline.add('Ready for pickup');
    notifyListeners();
  }

  void markOutForDelivery(String id) {
    final order = _findOrder(id);
    if (order == null || order.status != BusinessOrderStatus.ready) return;
    order.status = BusinessOrderStatus.outForDelivery;
    order.driverName ??= 'Driver assigned';
    order.driverNote = 'On the way to customer';
    order.driverLatLng = LatLng(
      (order.restaurantLatLng.latitude + order.customerLatLng.latitude) / 2,
      (order.restaurantLatLng.longitude + order.customerLatLng.longitude) / 2,
    );
    order.timeline.add('Picked up by driver');
    order.timeline.add('On the way to customer');
    notifyListeners();
  }

  void markDelivered(String id) {
    final order = _findOrder(id);
    if (order == null) return;
    if (order.status != BusinessOrderStatus.ready &&
        order.status != BusinessOrderStatus.outForDelivery) {
      return;
    }
    order.status = BusinessOrderStatus.history;
    order.historyKind = BusinessOrderHistoryKind.completed;
    order.timeline.add('Delivered');
    walletBalance += order.total * 0.85;
    notifyListeners();
  }

  /// Kept for older screens that still call markPickedUp.
  void markPickedUp(String id) => markOutForDelivery(id);

  void markPreparing(String id) {
    final order = _findOrder(id);
    if (order == null) return;
    order.status = BusinessOrderStatus.preparing;
    notifyListeners();
  }

  void toggleFoodAvailability(String foodId) {
    final item = _findMenu(foodId);
    if (item == null) return;
    item.isAvailable = !item.isAvailable;
    notifyListeners();
  }

  void updateFood(
    String foodId, {
    double? price,
    double? discountPrice,
    int? stock,
    int? prepMinutes,
    bool? isPopular,
    String? name,
    String? description,
  }) {
    final item = _findMenu(foodId);
    if (item == null) return;
    if (price != null && price > 0) item.price = price;
    if (discountPrice != null) item.discountPrice = discountPrice;
    if (stock != null && stock >= 0) item.stock = stock;
    if (prepMinutes != null) item.prepMinutes = prepMinutes;
    if (isPopular != null) item.isPopular = isPopular;
    if (name != null && name.trim().isNotEmpty) item.name = name.trim();
    if (description != null) item.description = description;
    notifyListeners();
  }

  void updateFoodPriceStock(String foodId, {double? price, int? stock}) {
    updateFood(foodId, price: price, stock: stock);
  }

  void addFood({
    required String name,
    required double price,
    required String category,
    String description = 'Newly added menu item',
    int prepMinutes = 15,
  }) {
    _menu.insert(
      0,
      BusinessMenuItem(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        description: description,
        imageUrl:
            'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600&h=600&fit=crop',
        price: price,
        category: category,
        stock: 20,
        isAvailable: true,
        prepMinutes: prepMinutes,
      ),
    );
    notifyListeners();
  }

  void removeFood(String foodId) {
    _menu.removeWhere((m) => m.id == foodId);
    notifyListeners();
  }

  void replyToReview(String reviewId, String reply) {
    BusinessReview? review;
    for (final r in _reviews) {
      if (r.id == reviewId) review = r;
    }
    if (review == null) return;
    review.reply = reply.trim();
    notifyListeners();
  }

  void togglePromotion(String id) {
    BusinessPromotion? promo;
    for (final p in _promotions) {
      if (p.id == id) promo = p;
    }
    if (promo == null) return;
    promo.active = !promo.active;
    notifyListeners();
  }

  void addPromotion({
    required String title,
    required String code,
    required String discountLabel,
  }) {
    _promotions.insert(
      0,
      BusinessPromotion(
        id: 'promo_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        code: code.toUpperCase(),
        discountLabel: discountLabel,
        active: true,
      ),
    );
    notifyListeners();
  }

  void updateRestaurant({
    String? name,
    String? description,
    String? phone,
    String? address,
    double? deliveryRadiusKm,
    double? minOrder,
  }) {
    if (name != null) restaurantName = name;
    if (description != null) this.description = description;
    if (phone != null) this.phone = phone;
    if (address != null) this.address = address;
    if (deliveryRadiusKm != null) this.deliveryRadiusKm = deliveryRadiusKm;
    if (minOrder != null) this.minOrder = minOrder;
    notifyListeners();
  }

  void updateWorkingHour(int index, {String? openTime, String? closeTime, bool? isClosed}) {
    if (index < 0 || index >= workingHours.length) return;
    final hour = workingHours[index];
    if (openTime != null) hour.openTime = openTime;
    if (closeTime != null) hour.closeTime = closeTime;
    if (isClosed != null) hour.isClosed = isClosed;
    notifyListeners();
  }

  BusinessOrder? _findOrder(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  BusinessMenuItem? _findMenu(String id) {
    try {
      return _menu.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }
}
