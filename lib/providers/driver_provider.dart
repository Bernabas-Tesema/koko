import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

enum DeliveryStatus { assigned, pickedUp, onTheWay, delivered }

extension DeliveryStatusLabel on DeliveryStatus {
  String get label {
    switch (this) {
      case DeliveryStatus.assigned:
        return 'Assigned';
      case DeliveryStatus.pickedUp:
        return 'Picked Up';
      case DeliveryStatus.onTheWay:
        return 'On the Way';
      case DeliveryStatus.delivered:
        return 'Delivered';
    }
  }
}

class DeliveryJob {
  DeliveryJob({
    required this.id,
    required this.restaurantName,
    required this.pickupAddress,
    required this.dropoffArea,
    required this.dropoffAddress,
    required this.feeEtb,
    required this.distanceKm,
    required this.pickup,
    required this.dropoff,
    required this.customerName,
    required this.customerPhone,
    this.status = DeliveryStatus.assigned,
    this.completedAt,
    this.rating,
  });

  final String id;
  final String restaurantName;
  final String pickupAddress;
  final String dropoffArea;
  final String dropoffAddress;
  final double feeEtb;
  final double distanceKm;
  final LatLng pickup;
  final LatLng dropoff;
  final String customerName;
  final String customerPhone;
  DeliveryStatus status;
  DateTime? completedAt;
  double? rating;

  DeliveryJob copyWith({
    DeliveryStatus? status,
    DateTime? completedAt,
    double? rating,
  }) {
    return DeliveryJob(
      id: id,
      restaurantName: restaurantName,
      pickupAddress: pickupAddress,
      dropoffArea: dropoffArea,
      dropoffAddress: dropoffAddress,
      feeEtb: feeEtb,
      distanceKm: distanceKm,
      pickup: pickup,
      dropoff: dropoff,
      customerName: customerName,
      customerPhone: customerPhone,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      rating: rating ?? this.rating,
    );
  }
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isCredit,
  });

  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final bool isCredit;
}

class DriverProvider extends ChangeNotifier {
  static const LatLng arbaMinchCenter = LatLng(6.0330, 37.5500);

  bool _isOnline = false;
  bool _availableForJobs = true;
  double _walletBalance = 1840;
  DeliveryJob? _activeDelivery;
  LatLng _currentLocation = arbaMinchCenter;
  DateTime? _lastGpsUpdate;
  Timer? _gpsTimer;
  final _random = Random(7);

  final List<DeliveryJob> _incomingRequests = [
    DeliveryJob(
      id: 'req_1',
      restaurantName: 'Lake View Kitchen',
      pickupAddress: 'Near Forty Springs, Arba Minch',
      dropoffArea: 'Secha',
      dropoffAddress: 'Secha Main Road, House 42',
      feeEtb: 85,
      distanceKm: 2.4,
      pickup: const LatLng(6.0267, 37.5565),
      dropoff: const LatLng(6.0368, 37.5482),
      customerName: 'Abebe Kebede',
      customerPhone: '+251911234567',
    ),
    DeliveryJob(
      id: 'req_2',
      restaurantName: 'Chamo Fish Grill',
      pickupAddress: 'Chamo Lakeside, Arba Minch',
      dropoffArea: 'Sikella',
      dropoffAddress: 'Sikella Market Area',
      feeEtb: 110,
      distanceKm: 3.8,
      pickup: const LatLng(6.0210, 37.5610),
      dropoff: const LatLng(6.0412, 37.5425),
      customerName: 'Sara Hailu',
      customerPhone: '+251922345678',
    ),
    DeliveryJob(
      id: 'req_3',
      restaurantName: 'Secha Burger House',
      pickupAddress: 'Secha Square, Arba Minch',
      dropoffArea: 'Kulfo',
      dropoffAddress: 'Kulfo Bridge Side',
      feeEtb: 70,
      distanceKm: 1.9,
      pickup: const LatLng(6.0345, 37.5490),
      dropoff: const LatLng(6.0280, 37.5380),
      customerName: 'Daniel Mekonnen',
      customerPhone: '+251933456789',
    ),
  ];

  final List<DeliveryJob> _deliveryHistory = [
    DeliveryJob(
      id: 'hist_1',
      restaurantName: 'Forty Springs Cafe',
      pickupAddress: 'Forty Springs Road',
      dropoffArea: 'Secha',
      dropoffAddress: 'Secha Apartments',
      feeEtb: 65,
      distanceKm: 1.6,
      pickup: const LatLng(6.0290, 37.5520),
      dropoff: const LatLng(6.0350, 37.5470),
      customerName: 'Hanna Tadesse',
      customerPhone: '+251944567890',
      status: DeliveryStatus.delivered,
      completedAt: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      rating: 5.0,
    ),
    DeliveryJob(
      id: 'hist_2',
      restaurantName: 'Nech Sar Kitchen',
      pickupAddress: 'Downtown Arba Minch',
      dropoffArea: 'Woze',
      dropoffAddress: 'Woze Residential',
      feeEtb: 95,
      distanceKm: 3.1,
      pickup: const LatLng(6.0320, 37.5550),
      dropoff: const LatLng(6.0450, 37.5600),
      customerName: 'Yonas Alemu',
      customerPhone: '+251955678901',
      status: DeliveryStatus.delivered,
      completedAt: DateTime.now().subtract(const Duration(days: 2)),
      rating: 4.5,
    ),
    DeliveryJob(
      id: 'hist_3',
      restaurantName: 'Lake View Kitchen',
      pickupAddress: 'Near Forty Springs',
      dropoffArea: 'Sikella',
      dropoffAddress: 'Sikella Block B',
      feeEtb: 80,
      distanceKm: 2.8,
      pickup: const LatLng(6.0267, 37.5565),
      dropoff: const LatLng(6.0400, 37.5430),
      customerName: 'Marta Girma',
      customerPhone: '+251966789012',
      status: DeliveryStatus.delivered,
      completedAt: DateTime.now().subtract(const Duration(days: 4)),
      rating: 4.8,
    ),
  ];

  final List<WalletTransaction> _transactions = [
    WalletTransaction(
      id: 'tx_1',
      title: 'Delivery · Forty Springs Cafe',
      amount: 65,
      date: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      isCredit: true,
    ),
    WalletTransaction(
      id: 'tx_2',
      title: 'Delivery · Nech Sar Kitchen',
      amount: 95,
      date: DateTime.now().subtract(const Duration(days: 2)),
      isCredit: true,
    ),
    WalletTransaction(
      id: 'tx_3',
      title: 'Withdrawal · CBE',
      amount: 500,
      date: DateTime.now().subtract(const Duration(days: 3)),
      isCredit: false,
    ),
    WalletTransaction(
      id: 'tx_4',
      title: 'Delivery · Lake View Kitchen',
      amount: 80,
      date: DateTime.now().subtract(const Duration(days: 4)),
      isCredit: true,
    ),
    WalletTransaction(
      id: 'tx_5',
      title: 'Delivery · Chamo Fish Grill',
      amount: 120,
      date: DateTime.now().subtract(const Duration(days: 5)),
      isCredit: true,
    ),
  ];

  // Profile mock
  String driverName = 'KOKO Driver';
  String driverPhone = '0913261014';
  String vehicleType = 'Motorcycle';
  String plateNumber = 'AM-3-4521';
  String licenseNumber = 'DL-AM-90821';
  final double rating = 4.9;
  int get totalDeliveries =>
      _deliveryHistory.where((d) => d.status == DeliveryStatus.delivered).length +
      (_activeDelivery?.status == DeliveryStatus.delivered ? 1 : 0);

  bool get isOnline => _isOnline;
  bool get availableForJobs => _availableForJobs;
  double get walletBalance => _walletBalance;
  DeliveryJob? get activeDelivery => _activeDelivery;
  List<DeliveryJob> get incomingRequests => List.unmodifiable(_incomingRequests);
  List<DeliveryJob> get deliveryHistory => List.unmodifiable(_deliveryHistory);
  List<DeliveryJob> get activeDeliveries {
    final list = <DeliveryJob>[];
    if (_activeDelivery != null) list.add(_activeDelivery!);
    return list;
  }

  List<WalletTransaction> get transactions => List.unmodifiable(_transactions);
  LatLng get currentLocation => _currentLocation;
  DateTime? get lastGpsUpdate => _lastGpsUpdate;

  double get todayEarnings {
    final now = DateTime.now();
    return _sumEarningsSince(DateTime(now.year, now.month, now.day));
  }

  double get weekEarnings {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    return _sumEarningsSince(DateTime(start.year, start.month, start.day));
  }

  double get monthEarnings {
    final now = DateTime.now();
    return _sumEarningsSince(DateTime(now.year, now.month));
  }

  double _sumEarningsSince(DateTime since) {
    return _transactions
        .where((t) => t.isCredit && !t.date.isBefore(since))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  void setOnline(bool value) {
    if (_isOnline == value) return;
    _isOnline = value;
    if (value) {
      _lastGpsUpdate = DateTime.now();
      _startGpsMock();
    } else {
      _stopGpsMock();
    }
    notifyListeners();
  }

  void syncProfile({String? phone, String? name}) {
    if (phone != null && phone.trim().isNotEmpty) {
      driverPhone = phone.trim();
    }
    if (name != null && name.trim().isNotEmpty) {
      driverName = name.trim();
    }
    notifyListeners();
  }

  void updateProfile({
    String? name,
    String? vehicleType,
    String? plateNumber,
    String? licenseNumber,
  }) {
    if (name != null && name.trim().isNotEmpty) driverName = name.trim();
    if (vehicleType != null && vehicleType.trim().isNotEmpty) {
      this.vehicleType = vehicleType.trim();
    }
    if (plateNumber != null && plateNumber.trim().isNotEmpty) {
      this.plateNumber = plateNumber.trim();
    }
    if (licenseNumber != null) this.licenseNumber = licenseNumber.trim();
    notifyListeners();
  }

  void updateVehicleInfo({
    required String vehicleType,
    required String plateNumber,
  }) {
    updateProfile(vehicleType: vehicleType, plateNumber: plateNumber);
  }

  void setAvailability(bool value) {
    _availableForJobs = value;
    notifyListeners();
  }

  void _startGpsMock() {
    _gpsTimer?.cancel();
    _gpsTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final active = _activeDelivery;
      if (active != null) {
        final target = active.status == DeliveryStatus.assigned
            ? active.pickup
            : active.dropoff;
        _currentLocation = LatLng(
          _currentLocation.latitude +
              (target.latitude - _currentLocation.latitude) * 0.18,
          _currentLocation.longitude +
              (target.longitude - _currentLocation.longitude) * 0.18,
        );
      } else {
        final jitterLat = (_random.nextDouble() - 0.5) * 0.0012;
        final jitterLng = (_random.nextDouble() - 0.5) * 0.0012;
        _currentLocation = LatLng(
          arbaMinchCenter.latitude + jitterLat,
          arbaMinchCenter.longitude + jitterLng,
        );
      }
      _lastGpsUpdate = DateTime.now();
      notifyListeners();
    });
  }

  void _stopGpsMock() {
    _gpsTimer?.cancel();
    _gpsTimer = null;
  }

  void accept(String requestId) {
    final index = _incomingRequests.indexWhere((r) => r.id == requestId);
    if (index < 0) return;
    if (_activeDelivery != null) return;

    final job = _incomingRequests.removeAt(index);
    job.status = DeliveryStatus.assigned;
    _activeDelivery = job;
    notifyListeners();
  }

  void reject(String requestId) {
    _incomingRequests.removeWhere((r) => r.id == requestId);
    notifyListeners();
  }

  void markPickedUp() {
    final active = _activeDelivery;
    if (active == null || active.status != DeliveryStatus.assigned) return;
    active.status = DeliveryStatus.pickedUp;
    notifyListeners();
  }

  void markOnTheWay() {
    final active = _activeDelivery;
    if (active == null) return;
    if (active.status != DeliveryStatus.pickedUp &&
        active.status != DeliveryStatus.assigned) {
      return;
    }
    active.status = DeliveryStatus.onTheWay;
    notifyListeners();
  }

  void markDelivered() {
    final active = _activeDelivery;
    if (active == null) return;
    if (active.status != DeliveryStatus.onTheWay &&
        active.status != DeliveryStatus.pickedUp) {
      return;
    }

    active.status = DeliveryStatus.delivered;
    active.completedAt = DateTime.now();
    active.rating = 4.5 + _random.nextDouble() * 0.5;

    _walletBalance += active.feeEtb;
    _transactions.insert(
      0,
      WalletTransaction(
        id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Delivery · ${active.restaurantName}',
        amount: active.feeEtb,
        date: DateTime.now(),
        isCredit: true,
      ),
    );
    _deliveryHistory.insert(0, active.copyWith());
    _activeDelivery = null;
    notifyListeners();
  }

  bool withdraw({
    required double amount,
    required String bank,
    required String account,
  }) {
    if (amount <= 0 || amount > _walletBalance) return false;
    if (bank.trim().isEmpty || account.trim().isEmpty) return false;

    _walletBalance -= amount;
    _transactions.insert(
      0,
      WalletTransaction(
        id: 'tx_w_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Withdrawal · $bank',
        amount: amount,
        date: DateTime.now(),
        isCredit: false,
      ),
    );
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _stopGpsMock();
    super.dispose();
  }
}
