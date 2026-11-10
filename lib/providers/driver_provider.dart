import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/api/api_config.dart';
import '../models/driver_models.dart';
import '../repositories/driver_repository.dart';

export '../models/driver_models.dart';

class DriverProvider extends ChangeNotifier {
  DriverProvider({DriverRepository? repository})
      : _repository = repository ?? DriverRepository() {
    _seed();
  }

  final DriverRepository _repository;
  static const LatLng arbaMinchCenter = LatLng(6.0330, 37.5500);
  static const Duration gpsInterval = Duration(seconds: 12);

  bool _isOnline = false;
  bool loading = false;
  String? errorMessage;
  String? locationMessage;
  DeliveryJob? _activeDelivery;
  LatLng _currentLocation = arbaMinchCenter;
  DateTime? _lastGpsUpdate;
  Timer? _gpsTimer;
  bool _trackingActive = false;
  final _random = Random(7);

  String driverName = 'KOKO Driver';
  String driverPhone = '0913261014';
  String vehicleType = 'Motorcycle';
  String plateNumber = 'AM-4521';
  String licenseNumber = '';
  String verificationStatus = 'Verified';
  String? photoUrl;
  double rating = 4.8;
  int totalDeliveries = 126;

  late List<DeliveryJob> _availableOffers;
  late List<DeliveryJob> _deliveryHistory;
  late List<DriverEarningRecord> _earnings;
  late List<DriverNotificationItem> _notifications;

  void _seed() {
    final now = DateTime.now();
    _availableOffers = [
      DeliveryJob(
        id: 'req_1',
        orderNumber: '#KK1042',
        restaurantName: 'Secha Kitchen',
        pickupAddress: 'Secha Main Road, Arba Minch',
        dropoffArea: 'Secha',
        dropoffAddress: 'Near Secha market, Arba Minch',
        feeEtb: 85,
        distanceKm: 2.4,
        etaMinutes: 22,
        pickup: const LatLng(6.0267, 37.5565),
        dropoff: const LatLng(6.0368, 37.5482),
        restaurantPhone: '0911000000',
        pickupNotes: 'Collect from counter · ask for KOKO',
        notes: '',
        status: DeliveryStatus.offered,
        offerExpiresAt: now.add(const Duration(seconds: 45)),
        items: const [
          DeliveryLineItem(name: 'KOKO Special Burger', quantity: 2),
          DeliveryLineItem(name: 'Crispy Chicken Burger', quantity: 1),
        ],
      ),
      DeliveryJob(
        id: 'req_2',
        orderNumber: '#KK1040',
        restaurantName: 'Chamo Fish Grill',
        pickupAddress: 'Chamo Lakeside, Arba Minch',
        dropoffArea: 'Sikela',
        dropoffAddress: 'Sikela · near bus station',
        feeEtb: 110,
        distanceKm: 3.8,
        etaMinutes: 30,
        pickup: const LatLng(6.0210, 37.5610),
        dropoff: const LatLng(6.0412, 37.5425),
        restaurantPhone: '0911556677',
        status: DeliveryStatus.offered,
        offerExpiresAt: now.add(const Duration(seconds: 60)),
        items: const [DeliveryLineItem(name: 'Grilled fish', quantity: 1)],
      ),
    ];

    // Demo in-progress job so home shows Current delivery + map details.
    _activeDelivery = DeliveryJob(
      id: 'active_demo',
      orderNumber: '#KK1025',
      restaurantName: 'Habesha Restaurant',
      pickupAddress: 'Habesha Restaurant, Arba Minch',
      dropoffArea: 'Kulfo',
      dropoffAddress: 'Customer delivery address · Kulfo, Arba Minch',
      feeEtb: 50,
      distanceKm: 2.1,
      etaMinutes: 18,
      pickup: const LatLng(6.0275, 37.5540),
      dropoff: const LatLng(6.0380, 37.5450),
      customerName: 'Meron Assefa',
      customerPhone: '0911889900',
      restaurantPhone: '0911221100',
      pickupNotes: 'Ask for KOKO bag at the counter',
      notes: 'Call on arrival · gate code 12',
      status: DeliveryStatus.onTheWay,
      requiresPod: true,
      items: const [
        DeliveryLineItem(name: 'Tibs special', quantity: 1),
        DeliveryLineItem(name: 'Injera set', quantity: 2),
      ],
    );
    _isOnline = true;
    _deliveryHistory = [
      DeliveryJob(
        id: 'h1',
        orderNumber: '#1035',
        restaurantName: 'Secha Kitchen',
        pickupAddress: 'Secha Main Road',
        dropoffArea: 'Chamo',
        dropoffAddress: 'Chamo lakeside',
        feeEtb: 90,
        distanceKm: 3.1,
        etaMinutes: 25,
        pickup: arbaMinchCenter,
        dropoff: const LatLng(6.02, 37.54),
        customerName: 'Meron Assefa',
        customerPhone: '0911889900',
        status: DeliveryStatus.delivered,
        completedAt: now.subtract(const Duration(hours: 3)),
        rating: 5,
      ),
      DeliveryJob(
        id: 'h2',
        orderNumber: '#1031',
        restaurantName: 'Lake View Kitchen',
        pickupAddress: 'Forty Springs',
        dropoffArea: 'Kulfo',
        dropoffAddress: 'Kulfo Bridge',
        feeEtb: 75,
        distanceKm: 2.0,
        etaMinutes: 18,
        pickup: arbaMinchCenter,
        dropoff: const LatLng(6.028, 37.538),
        customerName: 'Dawit Lemma',
        status: DeliveryStatus.delivered,
        completedAt: now.subtract(const Duration(days: 1)),
        rating: 4,
      ),
    ];

    _earnings = [
      DriverEarningRecord(
        id: 'e1',
        title: 'Delivery #KK1035',
        amount: 90,
        date: now.subtract(const Duration(hours: 3)),
        isCredit: true,
        orderRef: '#KK1035',
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e1b',
        title: 'Delivery #KK1038',
        amount: 80,
        date: now.subtract(const Duration(hours: 5)),
        isCredit: true,
        orderRef: '#KK1038',
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e1c',
        title: 'Delivery #KK1041',
        amount: 70,
        date: now.subtract(const Duration(hours: 1)),
        isCredit: true,
        orderRef: '#KK1041',
        payoutStatus: 'pending',
      ),
      DriverEarningRecord(
        id: 'e1d',
        title: 'Peak-hour bonus',
        amount: 50,
        date: now.subtract(const Duration(hours: 2)),
        isCredit: true,
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e1e',
        title: 'Delivery #KK1029',
        amount: 85,
        date: now.subtract(const Duration(hours: 6)),
        isCredit: true,
        orderRef: '#KK1029',
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e1f',
        title: 'Delivery #KK1027',
        amount: 75,
        date: now.subtract(const Duration(hours: 7)),
        isCredit: true,
        orderRef: '#KK1027',
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e2',
        title: 'Delivery #KK1031',
        amount: 75,
        date: now.subtract(const Duration(days: 1)),
        isCredit: true,
        orderRef: '#KK1031',
        payoutStatus: 'settled',
      ),
      DriverEarningRecord(
        id: 'e3',
        title: 'Weekend bonus',
        amount: 50,
        date: now.subtract(const Duration(days: 2)),
        isCredit: true,
        payoutStatus: 'settled',
      ),
    ];

    // Extra completed jobs today so dashboard "Completed today" looks real.
    _deliveryHistory = [
      for (var i = 0; i < 7; i++)
        DeliveryJob(
          id: 'h_today_$i',
          orderNumber: '#KK${1020 + i}',
          restaurantName: i.isEven ? 'Secha Kitchen' : 'Habesha Restaurant',
          pickupAddress: 'Arba Minch',
          dropoffArea: 'Secha',
          dropoffAddress: 'Arba Minch',
          feeEtb: 70 + i * 5.0,
          distanceKm: 2,
          etaMinutes: 20,
          pickup: arbaMinchCenter,
          dropoff: const LatLng(6.036, 37.548),
          status: DeliveryStatus.delivered,
          completedAt: now.subtract(Duration(hours: i + 1)),
          rating: 4.5 + (i % 2) * 0.5,
        ),
      ..._deliveryHistory,
    ];

    _notifications = [
      DriverNotificationItem(
        id: 'n1',
        title: 'New delivery request',
        body: 'Secha Kitchen · #1042 · ETB 85',
        type: 'new_request',
        createdAt: now.subtract(const Duration(minutes: 2)),
        orderId: 'req_1',
      ),
      DriverNotificationItem(
        id: 'n2',
        title: 'Admin announcement',
        body: 'Peak lunch hours — stay online near Secha.',
        type: 'admin',
        createdAt: now.subtract(const Duration(hours: 5)),
        read: true,
      ),
    ];
  }

  bool get isOnline => _isOnline;
  DeliveryJob? get activeDelivery => _activeDelivery;
  LatLng get currentLocation => _currentLocation;
  DateTime? get lastGpsUpdate => _lastGpsUpdate;
  bool get isTrackingLocation => _trackingActive;
  List<DeliveryJob> get availableOffers =>
      _isOnline ? List.unmodifiable(_availableOffers) : const [];
  List<DeliveryJob> get deliveryHistory => List.unmodifiable(_deliveryHistory);
  List<DriverEarningRecord> get earnings => List.unmodifiable(_earnings);
  List<DriverNotificationItem> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationCount => _notifications.where((n) => !n.read).length;

  int get todayCompletedCount {
    final start = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    return _deliveryHistory
        .where((j) =>
            j.status == DeliveryStatus.delivered &&
            j.completedAt != null &&
            !j.completedAt!.isBefore(start))
        .length;
  }

  int get activeOrderCount => _activeDelivery != null ? 1 : 0;

  double get todayEarnings => _sumEarnings(const Duration(days: 1));
  double get weekEarnings => _sumEarnings(const Duration(days: 7));
  double get monthEarnings => _sumEarnings(const Duration(days: 30));

  double get settledBalance {
    final credits = _earnings
        .where((e) => e.isCredit)
        .fold(0.0, (s, e) => s + e.amount);
    final debits = _earnings
        .where((e) => !e.isCredit)
        .fold(0.0, (s, e) => s + e.amount);
    return credits - debits;
  }

  /// Legacy aliases used by older screens.
  double get walletBalance => settledBalance;
  List<DriverEarningRecord> get transactions => earnings;
  bool get availableForJobs => _isOnline;

  double _sumEarnings(Duration lookback) {
    final start = DateTime.now().subtract(lookback);
    return _earnings
        .where((e) => e.isCredit && e.date.isAfter(start))
        .fold(0.0, (s, e) => s + e.amount);
  }

  void syncProfile({required String phone, required String name}) {
    if (name.trim().isNotEmpty) driverName = name.trim();
    if (phone.trim().isNotEmpty) driverPhone = phone.trim();
    notifyListeners();
  }

  void updateProfile({
    String? name,
    String? phone,
    String? vehicleType,
    String? plateNumber,
    String? licenseNumber,
  }) {
    if (name != null && name.trim().isNotEmpty) driverName = name.trim();
    if (phone != null && phone.trim().isNotEmpty) driverPhone = phone.trim();
    if (vehicleType != null) this.vehicleType = vehicleType;
    if (plateNumber != null) this.plateNumber = plateNumber;
    if (licenseNumber != null) this.licenseNumber = licenseNumber;
    notifyListeners();
  }

  void updateVehicleInfo({String? vehicleType, String? plateNumber, String? licenseNumber}) {
    if (vehicleType != null) this.vehicleType = vehicleType;
    if (plateNumber != null) this.plateNumber = plateNumber;
    if (licenseNumber != null) this.licenseNumber = licenseNumber;
    notifyListeners();
  }

  /// Test helper — bypasses GPS permission gate.
  @visibleForTesting
  void debugForceOnline(bool value) {
    _isOnline = value;
    notifyListeners();
  }

  Future<void> setOnline(bool value) async {
    if (value) {
      final ok = await ensureLocationPermission(
        reason: 'KOKO needs your location while you are online to offer nearby deliveries and share progress on active trips.',
      );
      if (!ok) {
        errorMessage = locationMessage ?? 'Location permission required to go online';
        notifyListeners();
        return;
      }
    }

    _isOnline = value;
    if (!value) {
      stopLocationTracking();
      locationMessage =
          'You are offline. You will not receive new delivery offers until you go online.';
    } else {
      locationMessage = null;
      await _refreshLocationOnce();
    }
    notifyListeners();

    if (ApiConfig.useRemoteApi) {
      try {
        await _repository.setAvailability(value);
      } catch (e) {
        errorMessage = e.toString();
        notifyListeners();
      }
    }
  }

  void setAvailability(bool value) => setOnline(value);

  Future<bool> ensureLocationPermission({String? reason}) async {
    locationMessage = reason;
    try {
      final service = await Geolocator.isLocationServiceEnabled();
      if (!service) {
        locationMessage =
            'Turn on location services so KOKO can show nearby restaurants and navigate deliveries.';
        notifyListeners();
        return false;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        locationMessage =
            'Location permission is required for active deliveries. Enable it in settings when you are ready.';
        notifyListeners();
        return false;
      }
      locationMessage = null;
      notifyListeners();
      return true;
    } catch (_) {
      locationMessage = 'Could not check location permission.';
      notifyListeners();
      return false;
    }
  }

  Future<void> _refreshLocationOnce() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      _currentLocation = LatLng(pos.latitude, pos.longitude);
      _lastGpsUpdate = DateTime.now();
      notifyListeners();
    } catch (_) {
      // Keep last known / mock center outdoors with poor GPS.
      _lastGpsUpdate = DateTime.now();
      notifyListeners();
    }
  }

  void startLocationTracking() {
    if (_trackingActive) return;
    _trackingActive = true;
    _gpsTimer?.cancel();
    _gpsTimer = Timer.periodic(gpsInterval, (_) async {
      await _refreshLocationOnce();
      if (ApiConfig.useRemoteApi && _activeDelivery != null) {
        try {
          await _repository.sendGps(
            lat: _currentLocation.latitude,
            lng: _currentLocation.longitude,
            orderId: _activeDelivery!.id,
          );
        } catch (_) {}
      } else if (_activeDelivery != null) {
        // Simulate slight movement for local demo.
        _currentLocation = LatLng(
          _currentLocation.latitude + (_random.nextDouble() - 0.5) * 0.0004,
          _currentLocation.longitude + (_random.nextDouble() - 0.5) * 0.0004,
        );
        _lastGpsUpdate = DateTime.now();
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void stopLocationTracking() {
    _trackingActive = false;
    _gpsTimer?.cancel();
    _gpsTimer = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (!ApiConfig.useRemoteApi) {
      notifyListeners();
      return;
    }
    loading = true;
    errorMessage = null;
    notifyListeners();
    try {
      _availableOffers = await _repository.fetchAvailableOffers();
      _activeDelivery = await _repository.fetchCurrent();
      if (_activeDelivery != null) {
        startLocationTracking();
      } else {
        stopLocationTracking();
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Atomic claim of an available offer (local + remote).
  Future<String?> claimOffer(String id) async {
    if (!_isOnline) return 'Go online to accept deliveries';
    if (_activeDelivery != null) return 'Finish your active delivery first';

    if (ApiConfig.useRemoteApi) {
      try {
        final job = await _repository.claimOffer(id);
        _availableOffers.removeWhere((j) => j.id == id);
        _activeDelivery = job.copyWith(status: DeliveryStatus.accepted);
        startLocationTracking();
        notifyListeners();
        return null;
      } catch (e) {
        return e.toString();
      }
    }

    final idx = _availableOffers.indexWhere((j) => j.id == id);
    if (idx < 0) return 'This delivery was taken by another driver';
    final job = _availableOffers.removeAt(idx);
    // Simulate race: mark claimed atomically in local list.
    _activeDelivery = job.copyWith(
      status: DeliveryStatus.accepted,
      customerName: 'Customer',
      customerPhone: '',
    );
    // Reveal full address after accept (local demo).
    _activeDelivery = DeliveryJob(
      id: job.id,
      orderNumber: job.orderNumber,
      restaurantName: job.restaurantName,
      pickupAddress: job.pickupAddress,
      dropoffArea: job.dropoffArea,
      dropoffAddress: job.dropoffArea == 'Secha'
          ? 'Secha Main Road, House 42'
          : '${job.dropoffArea} delivery address',
      feeEtb: job.feeEtb,
      distanceKm: job.distanceKm,
      etaMinutes: job.etaMinutes,
      pickup: job.pickup,
      dropoff: job.dropoff,
      customerName: 'Customer',
      customerPhone: '',
      restaurantPhone: job.restaurantPhone,
      notes: job.notes,
      pickupNotes: job.pickupNotes,
      status: DeliveryStatus.accepted,
      requiresPod: job.id == 'req_1',
      items: job.items,
    );
    _notifications.insert(
      0,
      DriverNotificationItem(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Delivery accepted',
        body: '${job.orderNumber} · head to ${job.restaurantName}',
        type: 'assignment',
        createdAt: DateTime.now(),
        orderId: job.id,
      ),
    );
    startLocationTracking();
    notifyListeners();
    return null;
  }

  Future<String?> declineOffer(String id) async {
    if (ApiConfig.useRemoteApi) {
      try {
        await _repository.declineOffer(id);
      } catch (e) {
        return e.toString();
      }
    }
    _availableOffers.removeWhere((j) => j.id == id);
    notifyListeners();
    return null;
  }

  /// Accept a push-assigned job (already on driver).
  Future<String?> acceptAssigned(String id) => claimOffer(id);

  Future<String?> reject(String id) => declineOffer(id);

  Future<String?> accept(String id) => claimOffer(id);

  String? advanceStatus(DeliveryStatus to, {String note = '', String? deliveryPin}) {
    final job = _activeDelivery;
    if (job == null) return 'No active delivery';
    if (!DriverStatusTransitions.canTransition(job.status, to)) {
      return 'Cannot move from ${job.status.label} to ${to.label}';
    }
    if (to == DeliveryStatus.delivered && job.requiresPod) {
      if (deliveryPin == null || deliveryPin.trim().length < 4) {
        return 'Enter the customer delivery PIN to confirm';
      }
      // Local demo PIN
      if (deliveryPin.trim() != '1234' && !ApiConfig.useRemoteApi) {
        return 'Incorrect delivery PIN';
      }
    }

    if (ApiConfig.useRemoteApi) {
      _repository
          .updateStatus(job.id, to, note: note, deliveryPin: deliveryPin)
          .then((remote) {
        _activeDelivery = remote;
        if (remote.status == DeliveryStatus.delivered) {
          _completeLocal(remote);
        }
        notifyListeners();
      }).catchError((e) {
        errorMessage = e.toString();
        notifyListeners();
      });
      // Optimistic UI
    }

    job.status = to;
    if (to == DeliveryStatus.pickedUp) {
      // Reveal customer contact after pickup verification.
      if (job.customerPhone.isEmpty) {
        _activeDelivery = job.copyWith(
          customerName: 'Abel Tadesse',
          customerPhone: '0911223344',
        );
      }
    }
    if (to == DeliveryStatus.delivered) {
      _completeLocal(_activeDelivery!);
    }
    notifyListeners();
    return null;
  }

  void _completeLocal(DeliveryJob job) {
    final done = job.copyWith(
      status: DeliveryStatus.delivered,
      completedAt: DateTime.now(),
    );
    _deliveryHistory.insert(0, done);
    _earnings.insert(
      0,
      DriverEarningRecord(
        id: 'e_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Delivery ${done.orderNumber}',
        amount: done.feeEtb,
        date: DateTime.now(),
        isCredit: true,
        orderRef: done.orderNumber,
      ),
    );
    totalDeliveries += 1;
    _activeDelivery = null;
    stopLocationTracking();
    _notifications.insert(
      0,
      DriverNotificationItem(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Delivery completed',
        body: '${done.orderNumber} · +ETB ${done.feeEtb.toStringAsFixed(0)}',
        type: 'delivery',
        createdAt: DateTime.now(),
        orderId: done.id,
      ),
    );
  }

  String? markArrivedRestaurant() =>
      advanceStatus(DeliveryStatus.arrivedRestaurant);

  String? markPickedUp() => advanceStatus(DeliveryStatus.pickedUp);

  String? markOnTheWay() => advanceStatus(DeliveryStatus.onTheWay);

  String? markArrivedCustomer() =>
      advanceStatus(DeliveryStatus.arrivedCustomer);

  String? markDelivered({String? deliveryPin}) =>
      advanceStatus(DeliveryStatus.delivered, deliveryPin: deliveryPin);

  String? reportFailed(String reason) =>
      advanceStatus(DeliveryStatus.failed, note: reason);

  DeliveryStatus? get nextSuggestedAction {
    final s = _activeDelivery?.status;
    if (s == null) return null;
    final next = DriverStatusTransitions.nextActions(s);
    if (next.contains(DeliveryStatus.arrivedRestaurant)) {
      return DeliveryStatus.arrivedRestaurant;
    }
    if (next.contains(DeliveryStatus.pickedUp)) return DeliveryStatus.pickedUp;
    if (next.contains(DeliveryStatus.onTheWay)) return DeliveryStatus.onTheWay;
    if (next.contains(DeliveryStatus.arrivedCustomer)) {
      return DeliveryStatus.arrivedCustomer;
    }
    if (next.contains(DeliveryStatus.delivered)) return DeliveryStatus.delivered;
    return null;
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

  /// Request payout against settled earnings (backend: POST /drivers/wallet/withdraw/).
  bool withdraw({
    required double amount,
    required String accountName,
    required String accountNumber,
    required String bankName,
  }) {
    if (amount <= 0 || amount > settledBalance) return false;
    if (accountName.trim().isEmpty || accountNumber.trim().isEmpty) return false;
    _earnings.insert(
      0,
      DriverEarningRecord(
        id: 'w_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Payout request · $bankName',
        amount: amount,
        date: DateTime.now(),
        isCredit: false,
        payoutStatus: 'pending',
      ),
    );
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }
}
