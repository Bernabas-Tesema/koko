import 'package:latlong2/latlong.dart';

/// Driver-facing delivery workflow (maps to Django Order.Status).
enum DeliveryStatus {
  offered,
  assigned,
  accepted,
  arrivedRestaurant,
  pickedUp,
  onTheWay,
  arrivedCustomer,
  delivered,
  cancelled,
  failed;

  String get label {
    switch (this) {
      case DeliveryStatus.offered:
        return 'Available';
      case DeliveryStatus.assigned:
        return 'Assigned';
      case DeliveryStatus.accepted:
        return 'Accepted';
      case DeliveryStatus.arrivedRestaurant:
        return 'At restaurant';
      case DeliveryStatus.pickedUp:
        return 'Picked up';
      case DeliveryStatus.onTheWay:
        return 'On the way';
      case DeliveryStatus.arrivedCustomer:
        return 'At customer';
      case DeliveryStatus.delivered:
        return 'Delivered';
      case DeliveryStatus.cancelled:
        return 'Cancelled';
      case DeliveryStatus.failed:
        return 'Failed';
    }
  }

  String get apiCode {
    switch (this) {
      case DeliveryStatus.offered:
        return 'ready';
      case DeliveryStatus.assigned:
        return 'driver_assigned';
      case DeliveryStatus.accepted:
        return 'driver_accepted';
      case DeliveryStatus.arrivedRestaurant:
        return 'arrived_at_restaurant';
      case DeliveryStatus.pickedUp:
        return 'picked_up';
      case DeliveryStatus.onTheWay:
        return 'on_the_way';
      case DeliveryStatus.arrivedCustomer:
        return 'arrived_at_customer';
      case DeliveryStatus.delivered:
        return 'delivered';
      case DeliveryStatus.cancelled:
        return 'cancelled';
      case DeliveryStatus.failed:
        return 'cancelled';
    }
  }

  static DeliveryStatus fromApi(String code) {
    switch (code) {
      case 'ready':
        return DeliveryStatus.offered;
      case 'driver_assigned':
        return DeliveryStatus.assigned;
      case 'driver_accepted':
        return DeliveryStatus.accepted;
      case 'arrived_at_restaurant':
        return DeliveryStatus.arrivedRestaurant;
      case 'picked_up':
        return DeliveryStatus.pickedUp;
      case 'on_the_way':
        return DeliveryStatus.onTheWay;
      case 'arrived_at_customer':
        return DeliveryStatus.arrivedCustomer;
      case 'delivered':
        return DeliveryStatus.delivered;
      case 'cancelled':
      case 'rejected':
      case 'refunded':
        return DeliveryStatus.cancelled;
      default:
        return DeliveryStatus.assigned;
    }
  }

  bool get isActive =>
      this == DeliveryStatus.assigned ||
      this == DeliveryStatus.accepted ||
      this == DeliveryStatus.arrivedRestaurant ||
      this == DeliveryStatus.pickedUp ||
      this == DeliveryStatus.onTheWay ||
      this == DeliveryStatus.arrivedCustomer;

  bool get revealCustomerContact =>
      this == DeliveryStatus.pickedUp ||
      this == DeliveryStatus.onTheWay ||
      this == DeliveryStatus.arrivedCustomer ||
      this == DeliveryStatus.delivered;
}

class DriverStatusTransitions {
  DriverStatusTransitions._();

  static const Map<DeliveryStatus, Set<DeliveryStatus>> allowed = {
    DeliveryStatus.offered: {DeliveryStatus.assigned, DeliveryStatus.accepted},
    DeliveryStatus.assigned: {DeliveryStatus.accepted, DeliveryStatus.cancelled},
    DeliveryStatus.accepted: {
      DeliveryStatus.arrivedRestaurant,
      DeliveryStatus.cancelled,
      DeliveryStatus.failed,
    },
    DeliveryStatus.arrivedRestaurant: {
      DeliveryStatus.pickedUp,
      DeliveryStatus.cancelled,
      DeliveryStatus.failed,
    },
    DeliveryStatus.pickedUp: {
      DeliveryStatus.onTheWay,
      DeliveryStatus.failed,
    },
    DeliveryStatus.onTheWay: {
      DeliveryStatus.arrivedCustomer,
      DeliveryStatus.delivered,
      DeliveryStatus.failed,
    },
    DeliveryStatus.arrivedCustomer: {
      DeliveryStatus.delivered,
      DeliveryStatus.failed,
    },
    DeliveryStatus.delivered: {},
    DeliveryStatus.cancelled: {},
    DeliveryStatus.failed: {},
  };

  static bool canTransition(DeliveryStatus from, DeliveryStatus to) =>
      allowed[from]?.contains(to) ?? false;

  static Set<DeliveryStatus> nextActions(DeliveryStatus from) =>
      allowed[from] ?? {};
}

class DeliveryLineItem {
  const DeliveryLineItem({
    required this.name,
    required this.quantity,
  });

  final String name;
  final int quantity;
}

class DeliveryJob {
  DeliveryJob({
    required this.id,
    required this.orderNumber,
    required this.restaurantName,
    required this.pickupAddress,
    required this.dropoffArea,
    required this.dropoffAddress,
    required this.feeEtb,
    required this.distanceKm,
    required this.etaMinutes,
    required this.pickup,
    required this.dropoff,
    this.customerName = '',
    this.customerPhone = '',
    this.restaurantPhone = '',
    this.notes = '',
    this.pickupNotes = '',
    this.status = DeliveryStatus.offered,
    this.requiresPod = false,
    this.completedAt,
    this.rating,
    this.items = const [],
    this.offerExpiresAt,
    this.cashToCollect = 0,
  });

  final String id;
  final String orderNumber;
  final String restaurantName;
  final String pickupAddress;
  final String dropoffArea;
  final String dropoffAddress;
  final double feeEtb;
  final double distanceKm;
  final int etaMinutes;
  final LatLng pickup;
  final LatLng dropoff;
  final String customerName;
  final String customerPhone;
  final String restaurantPhone;
  final String notes;
  final String pickupNotes;
  DeliveryStatus status;
  final bool requiresPod;
  DateTime? completedAt;
  double? rating;
  final List<DeliveryLineItem> items;
  /// When set, UI shows Accept countdown for new offers.
  final DateTime? offerExpiresAt;
  /// Amount the driver must collect in cash. Zero means the order is prepaid.
  final double cashToCollect;

  bool get isCash => cashToCollect > 0;
  String get paymentLabel => isCash ? 'Cash' : 'Prepaid';

  bool get canShowCustomerPhone => status.revealCustomerContact && customerPhone.isNotEmpty;

  /// Masked customer label for offers (privacy).
  String get customerDisplay {
    if (canShowCustomerPhone) return customerName.isEmpty ? 'Customer' : customerName;
    if (dropoffArea.isNotEmpty) return 'Customer in $dropoffArea';
    return 'Customer';
  }

  int? get offerSecondsLeft {
    final until = offerExpiresAt;
    if (until == null) return null;
    final s = until.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  DeliveryJob copyWith({
    DeliveryStatus? status,
    DateTime? completedAt,
    double? rating,
    String? customerName,
    String? customerPhone,
    DateTime? offerExpiresAt,
    double? cashToCollect,
  }) {
    return DeliveryJob(
      id: id,
      orderNumber: orderNumber,
      restaurantName: restaurantName,
      pickupAddress: pickupAddress,
      dropoffArea: dropoffArea,
      dropoffAddress: dropoffAddress,
      feeEtb: feeEtb,
      distanceKm: distanceKm,
      etaMinutes: etaMinutes,
      pickup: pickup,
      dropoff: dropoff,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      restaurantPhone: restaurantPhone,
      notes: notes,
      pickupNotes: pickupNotes,
      status: status ?? this.status,
      requiresPod: requiresPod,
      completedAt: completedAt ?? this.completedAt,
      rating: rating ?? this.rating,
      items: items,
      offerExpiresAt: offerExpiresAt ?? this.offerExpiresAt,
      cashToCollect: cashToCollect ?? this.cashToCollect,
    );
  }
}

class DriverEarningRecord {
  const DriverEarningRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isCredit,
    this.orderRef,
    this.payoutStatus = 'settled',
  });

  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final bool isCredit;
  final String? orderRef;
  final String payoutStatus;
}

class DriverNotificationItem {
  DriverNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.read = false,
    this.orderId,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final DateTime createdAt;
  bool read;
  final String? orderId;
}
