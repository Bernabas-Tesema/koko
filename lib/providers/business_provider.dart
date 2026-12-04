import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../core/api/api_client.dart';
import '../core/api/api_config.dart';
import '../data/mock_data.dart';
import '../models/business_models.dart';
import '../models/driver_models.dart';
import '../models/models.dart';
import '../repositories/business_repository.dart';

export '../models/business_models.dart';

class BusinessProvider extends ChangeNotifier {
  BusinessProvider({BusinessRepository? repository})
      : _repository = repository ?? BusinessRepository() {
    _seedLocal();
  }

  final BusinessRepository _repository;

  ApprovalStatus approvalStatus = ApprovalStatus.none;
  bool _isOpen = true;
  bool pauseNewOrders = false;
  bool temporaryClosure = false;
  bool loading = false;
  String? errorMessage;
  int defaultPrepMinutes = 20;
  String? lastCustomerOrderId;

  /// Fired when the kitchen marks an order ready, so a driver can pick it up.
  void Function(BusinessOrder order)? onReadyForDriver;
  double walletBalance = 0;
  double rating = 4.7;
  int ratingCount = 128;

  String restaurantId = 'local-secha';
  String restaurantName = 'Secha Kitchen';
  String ownerName = 'Restaurant Owner';
  String description =
      'Fresh Ethiopian & fast favorites from Secha. Open for delivery across Arba Minch.';
  String phone = '+251 91 100 0000';
  String address = 'Secha Main Road, Arba Minch';
  String cuisineInfo = 'Ethiopian, Fast food, Breakfast';
  String businessType = 'Restaurant';
  String tinNumber = '';
  String logoUrl =
      'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=200&h=200&fit=crop';
  String coverUrl =
      'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=1200&h=600&fit=crop';
  double latitude = 6.0267;
  double longitude = 37.5565;
  String businessLicenseDoc = '';
  String tradeLicenseDoc = '';
  String ownerIdDoc = '';
  String healthCertificateDoc = '';
  String? businessLicensePath;
  String? tradeLicensePath;
  String? ownerIdPath;
  String? healthCertificatePath;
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

  late List<BusinessMenuItem> _menu;
  late List<BusinessOrder> _orders;
  late List<BusinessReview> _reviews;
  late List<BusinessPromotion> _promotions;
  late List<BusinessNotification> _notifications;

  static final Set<String> _approvedPhones = {'0911000000', '0979858938'};
  static final Set<String> _pendingPhones = <String>{};
  static final Set<String> _rejectedPhones = <String>{};

  static const menuCategories = [
    'Breakfast',
    'Lunch',
    'Dinner',
    'Drinks',
    'Traditional Food',
  ];

  void _seedLocal() {
    _menu = MockData.foods.map((f) {
      final category = switch (f.category.toLowerCase()) {
        final c when c.contains('break') => 'Breakfast',
        final c when c.contains('drink') || c.contains('coffee') => 'Drinks',
        final c when c.contains('tibs') || c.contains('injera') => 'Traditional Food',
        final c when c.contains('dinner') => 'Dinner',
        _ => 'Lunch',
      };
      return BusinessMenuItem(
        id: f.id,
        name: f.name,
        description: f.description,
        imageUrl: f.imageUrl,
        price: f.price,
        category: category,
        stock: 18 + (f.id.hashCode % 20).abs(),
        isAvailable: true,
        isPopular: f.isPopular,
        prepMinutes: f.deliveryTimeMin.clamp(10, 45),
        extras: [
          MenuExtra(id: '${f.id}_e1', name: 'Extra sauce', price: 15),
          MenuExtra(id: '${f.id}_e2', name: 'Add cheese', price: 25),
        ],
      );
    }).toList();

    final now = DateTime.now();
    _orders = [
      BusinessOrder(
        id: 'bo1',
        orderNumber: '#1042',
        customerName: 'Abel Tadesse',
        customerPhone: '0911223344',
        deliveryAddress: 'Secha, near bus station',
        items: const [
          BusinessOrderLineItem(name: 'KOKO Special Burger', quantity: 2, unitPrice: 280),
          BusinessOrderLineItem(name: 'Crispy Chicken Burger', quantity: 1, unitPrice: 260),
        ],
        subtotal: 820,
        deliveryFee: 25,
        total: 845,
        placedAt: now.subtract(const Duration(minutes: 4)),
        status: BusinessOrderStatus.neu,
        paymentMethod: 'Telebirr',
        paymentStatus: 'Paid',
        notes: 'No onions please',
        timeline: ['Order placed · just now'],
      ),
      BusinessOrder(
        id: 'bo2',
        orderNumber: '#1041',
        customerName: 'Hanna Bekele',
        customerPhone: '0911334455',
        deliveryAddress: 'Sikela Market area',
        items: const [
          BusinessOrderLineItem(name: 'Morning Egg Sandwich', quantity: 2, unitPrice: 140),
        ],
        subtotal: 280,
        deliveryFee: 25,
        total: 305,
        placedAt: now.subtract(const Duration(minutes: 12)),
        status: BusinessOrderStatus.neu,
        paymentMethod: 'Cash',
        paymentStatus: 'Pending',
        timeline: ['Order placed · 12 min ago'],
      ),
      BusinessOrder(
        id: 'bo3',
        orderNumber: '#1040',
        customerName: 'Dawit Lemma',
        customerPhone: '0911445566',
        deliveryAddress: 'Arba Minch University gate',
        items: const [
          BusinessOrderLineItem(name: 'Tibs Special', quantity: 1, unitPrice: 320),
          BusinessOrderLineItem(name: 'Ethiopian Coffee', quantity: 1, unitPrice: 80),
        ],
        subtotal: 400,
        deliveryFee: 25,
        total: 425,
        placedAt: now.subtract(const Duration(minutes: 28)),
        status: BusinessOrderStatus.accepted,
        paymentMethod: 'Chapa',
        paymentStatus: 'Paid',
        timeline: ['Order placed', 'Accepted by restaurant'],
      ),
      BusinessOrder(
        id: 'bo4',
        orderNumber: '#1039',
        customerName: 'Sara Mekonnen',
        customerPhone: '0911556677',
        deliveryAddress: 'Kulfo bridge',
        items: const [
          BusinessOrderLineItem(name: 'Injera combo', quantity: 1, unitPrice: 220),
        ],
        subtotal: 220,
        deliveryFee: 25,
        total: 245,
        placedAt: now.subtract(const Duration(minutes: 40)),
        status: BusinessOrderStatus.preparing,
        paymentMethod: 'Cash',
        paymentStatus: 'Pending',
        timeline: ['Order placed', 'Accepted', 'Preparing'],
      ),
      BusinessOrder(
        id: 'bo5',
        orderNumber: '#1038',
        customerName: 'Yonas Hailu',
        customerPhone: '0911667788',
        deliveryAddress: 'Nech Sar lodge road',
        items: const [
          BusinessOrderLineItem(name: 'KOKO Special Burger', quantity: 1, unitPrice: 280),
        ],
        subtotal: 280,
        deliveryFee: 25,
        total: 305,
        placedAt: now.subtract(const Duration(hours: 1, minutes: 5)),
        status: BusinessOrderStatus.ready,
        driverNote: 'Waiting for driver pickup',
        driverName: 'Kebede M.',
        driverStatus: 'Assigned',
        paymentMethod: 'Telebirr',
        paymentStatus: 'Paid',
        timeline: ['Order placed', 'Accepted', 'Preparing', 'Ready for pickup'],
      ),
      BusinessOrder(
        id: 'bo8',
        orderNumber: '#1037',
        customerName: 'Liya Girma',
        customerPhone: '0911778899',
        deliveryAddress: 'Downtown Arba Minch',
        items: const [
          BusinessOrderLineItem(name: 'Margherita Pizza', quantity: 1, unitPrice: 350),
        ],
        subtotal: 350,
        deliveryFee: 25,
        total: 375,
        placedAt: now.subtract(const Duration(hours: 1, minutes: 40)),
        status: BusinessOrderStatus.pickedUp,
        driverName: 'Samson T.',
        driverStatus: 'On the way',
        driverNote: 'Picked up · 1.2 km away',
        paymentMethod: 'Cash',
        paymentStatus: 'Pending',
        driverLatLng: const LatLng(6.0310, 37.5520),
        timeline: [
          'Order placed',
          'Accepted',
          'Preparing',
          'Ready',
          'Picked up by driver',
        ],
      ),
      BusinessOrder(
        id: 'bo6',
        orderNumber: '#1035',
        customerName: 'Meron Assefa',
        customerPhone: '0911889900',
        deliveryAddress: 'Chamo lakeside',
        items: const [
          BusinessOrderLineItem(name: 'Margherita Pizza', quantity: 1, unitPrice: 350),
          BusinessOrderLineItem(name: 'Chocolate Lava Cake', quantity: 1, unitPrice: 170),
        ],
        subtotal: 520,
        deliveryFee: 25,
        discount: 20,
        total: 525,
        placedAt: now.subtract(const Duration(hours: 3)),
        status: BusinessOrderStatus.completed,
        paymentMethod: 'Telebirr',
        paymentStatus: 'Paid',
        timeline: ['Delivered · customer rated 5★'],
      ),
      BusinessOrder(
        id: 'bo7',
        orderNumber: '#1034',
        customerName: 'Kidus Alemu',
        customerPhone: '0911990011',
        deliveryAddress: 'Secha',
        items: const [
          BusinessOrderLineItem(name: 'Crispy Chicken Burger', quantity: 1, unitPrice: 260),
        ],
        subtotal: 260,
        deliveryFee: 25,
        total: 285,
        placedAt: now.subtract(const Duration(hours: 5)),
        status: BusinessOrderStatus.cancelled,
        paymentMethod: 'Cash',
        paymentStatus: 'Refunded',
        timeline: ['Cancelled by customer'],
      ),
    ];

    walletBalance = _orders
        .where((o) => o.status == BusinessOrderStatus.completed)
        .fold(0.0, (s, o) => s + _netForOrder(o));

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
    ];

    _promotions = [
      BusinessPromotion(
        id: 'p1',
        title: 'Lunch deal',
        code: 'SECHA10',
        discountLabel: '10% off',
        active: true,
      ),
    ];

    _notifications = [
      BusinessNotification(
        id: 'n1',
        title: 'New Order',
        body: 'New order #1042 from Abel Tadesse',
        type: 'new_order',
        createdAt: now.subtract(const Duration(minutes: 4)),
        orderId: 'bo1',
      ),
      BusinessNotification(
        id: 'n2',
        title: 'Driver assigned',
        body: 'Kebede M. assigned to order #1038',
        type: 'driver_assigned',
        createdAt: now.subtract(const Duration(minutes: 50)),
        orderId: 'bo5',
        read: true,
      ),
      BusinessNotification(
        id: 'n3',
        title: 'Payment update',
        body: 'Telebirr payment confirmed for #1042',
        type: 'payment',
        createdAt: now.subtract(const Duration(minutes: 3)),
        orderId: 'bo1',
      ),
      BusinessNotification(
        id: 'n4',
        title: 'Admin announcement',
        body: 'Weekend promo boost is live in Arba Minch.',
        type: 'admin',
        createdAt: now.subtract(const Duration(hours: 6)),
        read: true,
      ),
    ];
  }

  double _netForOrder(BusinessOrder o) {
    final gross = o.restaurantRevenue;
    return gross * (1 - ApiConfig.platformCommissionRate);
  }

  bool get isOpen => _isOpen && !pauseNewOrders && !temporaryClosure;
  bool get storeOpen => _isOpen && !temporaryClosure;

  List<BusinessMenuItem> get menu => List.unmodifiable(_menu);
  List<BusinessOrder> get orders => List.unmodifiable(_orders);
  List<BusinessReview> get reviews => List.unmodifiable(_reviews);
  List<BusinessPromotion> get promotions => List.unmodifiable(_promotions);
  List<BusinessNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationCount => _notifications.where((n) => !n.read).length;

  List<BusinessOrder> ordersByStatus(BusinessOrderStatus status) =>
      _orders.where((o) => o.status == status).toList();

  List<BusinessOrder> get pendingOrders => ordersByStatus(BusinessOrderStatus.neu);

  List<BusinessOrder> get kitchenOrders => _orders
      .where(
        (o) =>
            o.status == BusinessOrderStatus.accepted ||
            o.status == BusinessOrderStatus.preparing ||
            o.status == BusinessOrderStatus.ready,
      )
      .toList();

  List<BusinessOrder> ordersForPhone(String phone) {
    final wanted = phone.replaceAll(RegExp(r'\D'), '');
    if (wanted.isEmpty) return const [];
    return _orders.where((order) {
      final digits = order.customerPhone.replaceAll(RegExp(r'\D'), '');
      return digits.endsWith(wanted) || wanted.endsWith(digits);
    }).toList();
  }

  List<BusinessOrder> get recentHistory => _orders
      .where((o) =>
          o.status == BusinessOrderStatus.completed ||
          o.status == BusinessOrderStatus.cancelled ||
          o.status == BusinessOrderStatus.rejected ||
          o.status == BusinessOrderStatus.pickedUp)
      .toList()
    ..sort((a, b) => b.placedAt.compareTo(a.placedAt));

  DateTime get _todayStart {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool _isToday(BusinessOrder o) => !o.placedAt.isBefore(_todayStart);

  List<BusinessOrder> get _todayOrders => _orders.where(_isToday).toList();

  int get todayOrdersCount => _todayOrders.length;

  double get todaySalesEtb => _todayOrders
      .where((o) =>
          o.status == BusinessOrderStatus.completed ||
          o.status == BusinessOrderStatus.pickedUp ||
          o.status == BusinessOrderStatus.ready ||
          o.status == BusinessOrderStatus.preparing ||
          o.status == BusinessOrderStatus.accepted)
      .fold(0.0, (s, o) => s + o.restaurantRevenue);

  int get todayPendingCount =>
      _todayOrders.where((o) => o.status == BusinessOrderStatus.neu).length;

  int get todayCompletedCount => _todayOrders
      .where((o) => o.status == BusinessOrderStatus.completed)
      .length;

  double get todayAvgOrderValue {
    final done = _todayOrders
        .where((o) => o.status == BusinessOrderStatus.completed)
        .toList();
    if (done.isEmpty) return 0;
    return done.fold(0.0, (s, o) => s + o.total) / done.length;
  }

  /// Legacy getters used by older analytics UI.
  double get todayRevenue => todaySalesEtb;
  int get avgPrepMinutes => defaultPrepMinutes;

  int get completedCount =>
      _orders.where((o) => o.status == BusinessOrderStatus.completed).length;

  int get cancelledCount => _orders
      .where((o) =>
          o.status == BusinessOrderStatus.cancelled ||
          o.status == BusinessOrderStatus.rejected)
      .length;

  double get averageReviewRating {
    if (_reviews.isEmpty) return rating;
    return _reviews.map((r) => r.rating).reduce((a, b) => a + b) / _reviews.length;
  }

  BusinessSalesSummary salesSummary({Duration lookback = const Duration(days: 1)}) {
    final start = DateTime.now().subtract(lookback);
    final scoped = _orders.where((o) => o.placedAt.isAfter(start)).toList();
    final completed =
        scoped.where((o) => o.status == BusinessOrderStatus.completed).toList();
    final cancelled = scoped
        .where((o) =>
            o.status == BusinessOrderStatus.cancelled ||
            o.status == BusinessOrderStatus.rejected)
        .toList();

    final gross = completed.fold(0.0, (s, o) => s + o.subtotal);
    final discounts = completed.fold(0.0, (s, o) => s + o.discount);
    final deliveryFees = completed.fold(0.0, (s, o) => s + o.deliveryFee);
    final refunds = cancelled.fold(0.0, (s, o) => s + o.restaurantRevenue);
    final afterDiscount = gross - discounts;
    final commission = afterDiscount * ApiConfig.platformCommissionRate;
    final net = afterDiscount - commission;

    final byPay = <String, double>{};
    for (final o in completed) {
      byPay[o.paymentMethod] = (byPay[o.paymentMethod] ?? 0) + o.restaurantRevenue;
    }

    final foodCounts = <String, int>{};
    for (final o in completed) {
      for (final i in o.items) {
        foodCounts[i.name] = (foodCounts[i.name] ?? 0) + i.quantity;
      }
    }
    final top = foodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return BusinessSalesSummary(
      grossSales: gross,
      discounts: discounts,
      refunds: refunds,
      deliveryFees: deliveryFees,
      platformCommission: commission,
      netEarnings: net,
      orderCount: scoped.length,
      cancelledCount: cancelled.length,
      completedCount: completed.length,
      avgOrderValue: completed.isEmpty ? 0 : completed.fold(0.0, (s, o) => s + o.total) / completed.length,
      byPaymentMethod: byPay,
      topFoods: top.take(5).toList(),
    );
  }

  List<MapEntry<String, int>> get topFoods => salesSummary(lookback: const Duration(days: 30)).topFoods;

  Future<void> refreshFromApi() async {
    if (!ApiConfig.useRemoteApi) {
      errorMessage = null;
      notifyListeners();
      return;
    }
    loading = true;
    errorMessage = null;
    notifyListeners();
    try {
      try {
        final r = await _repository.fetchMyRestaurant();
        if (r != null) {
          restaurantId = '${r['id']}';
          restaurantName = '${r['name'] ?? restaurantName}';
          address = '${r['address'] ?? address}';
          phone = '${r['phone'] ?? phone}';
          description = '${r['description'] ?? description}';
          latitude = asDouble(r['latitude']) ?? latitude;
          longitude = asDouble(r['longitude']) ?? longitude;
          rating = asDouble(r['rating']) ?? rating;
          ratingCount = asInt(r['rating_count']) ?? ratingCount;
          _isOpen = r['is_open'] != false;
        }
      } catch (_) {}
      final remote = await _repository.fetchOrders();
      _orders = remote;
      try {
        _notifications = await _repository.fetchNotifications();
      } catch (_) {}
      walletBalance = _orders
          .where((o) => o.status == BusinessOrderStatus.completed)
          .fold(0.0, (s, o) => s + _netForOrder(o));
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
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
    String? businessLicensePath,
    String? tradeLicensePath,
    String? ownerIdPath,
    String? healthCertificatePath,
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
    this.businessLicensePath = businessLicensePath;
    this.tradeLicensePath = tradeLicensePath;
    this.ownerIdPath = ownerIdPath;
    this.healthCertificatePath = healthCertificatePath;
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

  Future<void> toggleOpen() async {
    _isOpen = !_isOpen;
    notifyListeners();
    if (ApiConfig.useRemoteApi) {
      try {
        await _repository.setRestaurantOpen(restaurantId, _isOpen);
      } catch (e) {
        errorMessage = e.toString();
        notifyListeners();
      }
    }
  }

  void setOpen(bool value) {
    _isOpen = value;
    notifyListeners();
  }

  void setPauseNewOrders(bool value) {
    pauseNewOrders = value;
    notifyListeners();
  }

  void setTemporaryClosure(bool value) {
    temporaryClosure = value;
    notifyListeners();
  }

  void setDefaultPrepMinutes(int minutes) {
    defaultPrepMinutes = minutes.clamp(5, 90);
    notifyListeners();
  }

  /// Enforces valid restaurant transitions. Returns error message or null.
  String? transitionOrder(
    String id,
    BusinessOrderStatus to, {
    String note = '',
  }) {
    final order = _findOrder(id);
    if (order == null) return 'Order not found';
    if (!BusinessOrderTransitions.canRestaurantTransition(order.status, to)) {
      return 'Cannot move from ${order.status.label} to ${to.label}';
    }
    if (to == BusinessOrderStatus.rejected && note.trim().isEmpty) {
      return 'Rejection reason is required';
    }
    if (to == BusinessOrderStatus.completed) {
      return 'Restaurant cannot mark orders as delivered after driver pickup';
    }

    final from = order.status;
    order.status = to;
    if (to == BusinessOrderStatus.rejected) {
      order.rejectionReason = note.trim();
      order.timeline.add('Rejected · ${note.trim()}');
    } else if (to == BusinessOrderStatus.accepted) {
      order.timeline.add('Accepted by restaurant');
    } else if (to == BusinessOrderStatus.preparing) {
      order.timeline.add('Preparing');
    } else if (to == BusinessOrderStatus.ready) {
      order.driverNote ??= 'Waiting for driver pickup';
      order.timeline.add('Ready for pickup');
    } else if (to == BusinessOrderStatus.cancelled) {
      order.timeline.add(note.isEmpty ? 'Cancelled' : 'Cancelled · $note');
    }

    _pushNotificationForTransition(order, from, to);
    notifyListeners();
    if (to == BusinessOrderStatus.ready) {
      onReadyForDriver?.call(order);
    }

    if (ApiConfig.useRemoteApi) {
      _repository.updateOrderStatus(id, to, note: note).then((remote) {
        final idx = _orders.indexWhere((o) => o.id == id);
        if (idx >= 0) {
          _orders[idx] = remote;
          notifyListeners();
        }
      }).catchError((e) {
        errorMessage = e.toString();
        notifyListeners();
      });
    }
    return null;
  }

  void _pushNotificationForTransition(
    BusinessOrder order,
    BusinessOrderStatus from,
    BusinessOrderStatus to,
  ) {
    _notifications.insert(
      0,
      BusinessNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order ${order.orderNumber}',
        body: '${from.label} → ${to.label}',
        type: 'order_status',
        createdAt: DateTime.now(),
        orderId: order.id,
      ),
    );
  }

  /// Customer checkout. Returns an error message, or null when the kitchen has the order.
  String? receiveCustomerOrder({
    required String customerName,
    required String customerPhone,
    required String address,
    required List<CartItem> items,
    required String paymentMethod,
    required double subtotal,
    required double deliveryFee,
    required double discount,
    required double total,
    required String restaurantName,
    required String pickupAddress,
    required double restaurantLat,
    required double restaurantLng,
    String notes = '',
  }) {
    if (!_isOpen || pauseNewOrders || temporaryClosure) {
      return 'The restaurant is not taking new orders right now';
    }
    if (items.isEmpty) return 'Your cart is empty';
    final id = 'live_${DateTime.now().millisecondsSinceEpoch}';
    final number = '#${1100 + _orders.length}';
    final cash = paymentMethod.toLowerCase().contains('cash');
    final order = BusinessOrder(
      id: id,
      orderNumber: number,
      customerName: customerName.trim().isEmpty ? 'KOKO Customer' : customerName.trim(),
      customerPhone: customerPhone,
      deliveryAddress: address.trim().isEmpty ? 'Arba Minch' : address.trim(),
      items: [
        for (final item in items)
          BusinessOrderLineItem(
            name: item.food.name,
            quantity: item.quantity,
            unitPrice: item.quantity == 0 ? item.food.price : item.lineTotal / item.quantity,
          ),
      ],
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discount: discount,
      total: total,
      placedAt: DateTime.now(),
      status: BusinessOrderStatus.neu,
      paymentMethod: paymentMethod,
      paymentStatus: cash ? 'Pending' : 'Paid',
      notes: notes,
      restaurantLabel: restaurantName,
      pickupAddress: pickupAddress,
      restaurantLatLng: LatLng(restaurantLat, restaurantLng),
      customerLatLng: const LatLng(6.0368, 37.5482),
      timeline: ['Order placed by the customer'],
    );
    _orders.insert(0, order);
    lastCustomerOrderId = id;
    _notifications.insert(
      0,
      BusinessNotification(
        id: 'n_$id',
        title: 'New order $number',
        body: '${order.customerName} · ${order.itemsSummary}',
        type: 'order_status',
        createdAt: DateTime.now(),
        orderId: id,
      ),
    );
    notifyListeners();
    return null;
  }

  /// Driver progress updates the same order the restaurant and customer are watching.
  void applyDriverProgress(DeliveryJob job) {
    final order = _findOrder(job.id);
    if (order == null) return;
    order.driverName = 'KOKO Driver';
    order.driverStatus = job.status.label;
    final moving = job.status == DeliveryStatus.pickedUp ||
        job.status == DeliveryStatus.onTheWay ||
        job.status == DeliveryStatus.arrivedCustomer;
    if (moving && order.status == BusinessOrderStatus.ready) {
      systemTransition(order.id, BusinessOrderStatus.pickedUp);
    }
    if (job.status == DeliveryStatus.delivered) {
      if (order.status == BusinessOrderStatus.ready) {
        systemTransition(order.id, BusinessOrderStatus.pickedUp);
      }
      if (order.status == BusinessOrderStatus.pickedUp) {
        systemTransition(order.id, BusinessOrderStatus.completed);
      }
    } else if (job.status == DeliveryStatus.cancelled || job.status == DeliveryStatus.failed) {
      if (!order.isTerminal) {
        order.status = BusinessOrderStatus.cancelled;
        order.timeline.add('Delivery cancelled');
      }
    } else if (job.status == DeliveryStatus.accepted ||
        job.status == DeliveryStatus.arrivedRestaurant) {
      final note = job.status == DeliveryStatus.accepted
          ? 'Driver accepted · heading to the kitchen'
          : 'Driver is at the kitchen';
      if (!order.timeline.contains(note)) order.timeline.add(note);
    }
    order.driverStatus = job.status.label;
    notifyListeners();
  }

  String? acceptOrder(String id) =>
      transitionOrder(id, BusinessOrderStatus.accepted);

  String? rejectOrder(String id, {required String reason}) =>
      transitionOrder(id, BusinessOrderStatus.rejected, note: reason);

  String? startPreparing(String id) =>
      transitionOrder(id, BusinessOrderStatus.preparing);

  String? markReady(String id) => transitionOrder(id, BusinessOrderStatus.ready);

  /// Driver / system only — used by simulations & tests.
  String? systemTransition(String id, BusinessOrderStatus to) {
    final order = _findOrder(id);
    if (order == null) return 'Order not found';
    if (!BusinessOrderTransitions.canSystemTransition(order.status, to)) {
      return 'Invalid system transition';
    }
    order.status = to;
    if (to == BusinessOrderStatus.pickedUp) {
      order.driverName ??= 'Driver';
      order.driverStatus = 'Picked up';
      order.driverNote = 'Picked up by driver';
      order.timeline.add('Picked up by driver');
      order.driverLatLng = LatLng(
        (order.restaurantLatLng.latitude + order.customerLatLng.latitude) / 2,
        (order.restaurantLatLng.longitude + order.customerLatLng.longitude) / 2,
      );
    } else if (to == BusinessOrderStatus.completed) {
      order.timeline.add('Delivered');
      walletBalance += _netForOrder(order);
    }
    notifyListeners();
    return null;
  }

  @Deprecated('Use startPreparing')
  void markPreparing(String id) => startPreparing(id);

  @Deprecated('Restaurant cannot mark delivered after pickup')
  void markDelivered(String id) {
    // Intentionally blocked for restaurant owners.
  }

  @Deprecated('Driver action')
  void markOutForDelivery(String id) =>
      systemTransition(id, BusinessOrderStatus.pickedUp);

  @Deprecated('Driver action')
  void markPickedUp(String id) => systemTransition(id, BusinessOrderStatus.pickedUp);

  void toggleFoodAvailability(String foodId) {
    final item = _findMenu(foodId);
    if (item == null) return;
    item.isAvailable = !item.isAvailable;
    notifyListeners();
  }

  void setFoodOutOfStock(String foodId, bool out) {
    final item = _findMenu(foodId);
    if (item == null) return;
    item.isOutOfStock = out;
    if (out) item.stock = 0;
    notifyListeners();
  }

  void updateFood(
    String foodId, {
    double? price,
    double? discountPrice,
    int? stock,
    int? prepMinutes,
    bool? isPopular,
    bool? isAvailable,
    bool? isOutOfStock,
    String? name,
    String? description,
    String? category,
    List<MenuExtra>? extras,
  }) {
    final item = _findMenu(foodId);
    if (item == null) return;
    if (price != null && price > 0) item.price = price;
    if (discountPrice != null) item.discountPrice = discountPrice;
    if (stock != null && stock >= 0) item.stock = stock;
    if (prepMinutes != null) item.prepMinutes = prepMinutes;
    if (isPopular != null) item.isPopular = isPopular;
    if (isAvailable != null) item.isAvailable = isAvailable;
    if (isOutOfStock != null) item.isOutOfStock = isOutOfStock;
    if (name != null && name.trim().isNotEmpty) item.name = name.trim();
    if (description != null) item.description = description;
    if (category != null) item.category = category;
    if (extras != null) {
      item.extras
        ..clear()
        ..addAll(extras);
    }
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
    String? localImagePath,
    List<int>? localImageBytes,
    String? imageUrl,
    List<MenuExtra>? extras,
  }) {
    _menu.insert(
      0,
      BusinessMenuItem(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        description: description,
        imageUrl: imageUrl ??
            'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600&h=600&fit=crop',
        price: price,
        category: category,
        stock: 20,
        isAvailable: true,
        prepMinutes: prepMinutes,
        localImagePath: localImagePath,
        localImageBytes: localImageBytes,
        extras: extras ?? [],
      ),
    );
    notifyListeners();
  }

  void deactivateFood(String foodId) {
    final item = _findMenu(foodId);
    if (item == null) return;
    item.isAvailable = false;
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
    String? cuisineInfo,
    String? logoUrl,
    String? coverUrl,
    double? latitude,
    double? longitude,
    double? deliveryRadiusKm,
    double? minOrder,
  }) {
    if (name != null) restaurantName = name;
    if (description != null) this.description = description;
    if (phone != null) this.phone = phone;
    if (address != null) this.address = address;
    if (cuisineInfo != null) this.cuisineInfo = cuisineInfo;
    if (logoUrl != null) this.logoUrl = logoUrl;
    if (coverUrl != null) this.coverUrl = coverUrl;
    if (latitude != null) this.latitude = latitude;
    if (longitude != null) this.longitude = longitude;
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

  void markNotificationRead(String id) {
    for (final n in _notifications) {
      if (n.id == id) n.read = true;
    }
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final n in _notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  BusinessOrder? _findOrder(String id) {
    try {
      return _orders.firstWhere((o) => o.id == id);
    } catch (_) {
      return null;
    }
  }

  BusinessOrder? findOrder(String id) => _findOrder(id);

  BusinessMenuItem? _findMenu(String id) {
    try {
      return _menu.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  BusinessMenuItem? findMenu(String id) => _findMenu(id);
}
