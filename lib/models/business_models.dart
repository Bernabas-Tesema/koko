import 'package:latlong2/latlong.dart';

/// Aligns with Django `Order.Status` for business-facing UI.
enum BusinessOrderStatus {
  neu,
  accepted,
  preparing,
  ready,
  pickedUp,
  completed,
  cancelled,
  rejected;

  String get label {
    switch (this) {
      case BusinessOrderStatus.neu:
        return 'New';
      case BusinessOrderStatus.accepted:
        return 'Accepted';
      case BusinessOrderStatus.preparing:
        return 'Preparing';
      case BusinessOrderStatus.ready:
        return 'Ready for Pickup';
      case BusinessOrderStatus.pickedUp:
        return 'Picked Up';
      case BusinessOrderStatus.completed:
        return 'Completed';
      case BusinessOrderStatus.cancelled:
        return 'Cancelled';
      case BusinessOrderStatus.rejected:
        return 'Rejected';
    }
  }

  /// API / Django status codes.
  String get apiCode {
    switch (this) {
      case BusinessOrderStatus.neu:
        return 'pending';
      case BusinessOrderStatus.accepted:
        return 'accepted';
      case BusinessOrderStatus.preparing:
        return 'preparing';
      case BusinessOrderStatus.ready:
        return 'ready';
      case BusinessOrderStatus.pickedUp:
        return 'picked_up';
      case BusinessOrderStatus.completed:
        return 'delivered';
      case BusinessOrderStatus.cancelled:
        return 'cancelled';
      case BusinessOrderStatus.rejected:
        return 'rejected';
    }
  }

  static BusinessOrderStatus fromApi(String code) {
    switch (code) {
      case 'pending':
        return BusinessOrderStatus.neu;
      case 'accepted':
        return BusinessOrderStatus.accepted;
      case 'preparing':
        return BusinessOrderStatus.preparing;
      case 'ready':
      case 'driver_assigned':
        return BusinessOrderStatus.ready;
      case 'picked_up':
      case 'on_the_way':
        return BusinessOrderStatus.pickedUp;
      case 'delivered':
        return BusinessOrderStatus.completed;
      case 'cancelled':
      case 'refunded':
        return BusinessOrderStatus.cancelled;
      case 'rejected':
        return BusinessOrderStatus.rejected;
      default:
        return BusinessOrderStatus.neu;
    }
  }
}

/// Valid restaurant-owned transitions only.
/// After [pickedUp], restaurant cannot mark delivered.
class BusinessOrderTransitions {
  BusinessOrderTransitions._();

  static const Map<BusinessOrderStatus, Set<BusinessOrderStatus>> restaurantAllowed = {
    BusinessOrderStatus.neu: {
      BusinessOrderStatus.accepted,
      BusinessOrderStatus.rejected,
    },
    BusinessOrderStatus.accepted: {
      BusinessOrderStatus.preparing,
      BusinessOrderStatus.cancelled,
    },
    BusinessOrderStatus.preparing: {
      BusinessOrderStatus.ready,
    },
    BusinessOrderStatus.ready: {
      // Driver assigns / picks up — restaurant does not advance further.
    },
    BusinessOrderStatus.pickedUp: {},
    BusinessOrderStatus.completed: {},
    BusinessOrderStatus.cancelled: {},
    BusinessOrderStatus.rejected: {},
  };

  /// Driver / system transitions (not restaurant UI).
  static const Map<BusinessOrderStatus, Set<BusinessOrderStatus>> systemAllowed = {
    BusinessOrderStatus.ready: {
      BusinessOrderStatus.pickedUp,
    },
    BusinessOrderStatus.pickedUp: {
      BusinessOrderStatus.completed,
    },
  };

  static bool canRestaurantTransition(BusinessOrderStatus from, BusinessOrderStatus to) {
    return restaurantAllowed[from]?.contains(to) ?? false;
  }

  static bool canSystemTransition(BusinessOrderStatus from, BusinessOrderStatus to) {
    return systemAllowed[from]?.contains(to) ?? false;
  }

  static Set<BusinessOrderStatus> nextRestaurantActions(BusinessOrderStatus from) {
    return restaurantAllowed[from] ?? {};
  }
}

class BusinessOrderLineItem {
  const BusinessOrderLineItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.customizations = '',
  });

  final String name;
  final int quantity;
  final double unitPrice;
  final String customizations;

  double get lineTotal => unitPrice * quantity;
}

class BusinessOrder {
  BusinessOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.placedAt,
    required this.status,
    this.discount = 0,
    this.tax = 0,
    this.serviceFee = 0,
    this.notes = '',
    this.paymentMethod = 'Cash',
    this.paymentStatus = 'Pending',
    this.rejectionReason,
    this.driverNote,
    this.driverName,
    this.driverStatus,
    this.prepMinutes = 20,
    this.restaurantLabel = 'Secha Kitchen',
    this.pickupAddress = 'Secha Main Road, Arba Minch',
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
  final List<BusinessOrderLineItem> items;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double tax;
  final double serviceFee;
  final double total;
  final DateTime placedAt;
  BusinessOrderStatus status;
  String notes;
  String paymentMethod;
  String paymentStatus;
  String? rejectionReason;
  String? driverNote;
  String? driverName;
  String? driverStatus;
  final int prepMinutes;
  final String restaurantLabel;
  final String pickupAddress;
  final LatLng restaurantLatLng;
  final LatLng customerLatLng;
  LatLng? driverLatLng;
  final List<String> timeline;

  String get itemsSummary =>
      items.map((i) => '${i.name} ×${i.quantity}').join(', ');

  int get itemCount => items.fold(0, (s, i) => s + i.quantity);

  /// Restaurant revenue excludes delivery fee (platform/driver).
  double get restaurantRevenue => subtotal - discount;

  String get statusLabel => status.label;

  bool get isTerminal =>
      status == BusinessOrderStatus.completed ||
      status == BusinessOrderStatus.cancelled ||
      status == BusinessOrderStatus.rejected;

  /// Legacy alias used by older screens.
  bool get isHistory => isTerminal;
}

class MenuExtra {
  MenuExtra({
    required this.id,
    required this.name,
    required this.price,
    this.isAvailable = true,
  });

  final String id;
  String name;
  double price;
  bool isAvailable;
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
    this.isOutOfStock = false,
    this.isPopular = false,
    this.prepMinutes = 15,
    this.localImagePath,
    this.localImageBytes,
    List<MenuExtra>? extras,
  }) : extras = extras ?? [];

  final String id;
  String name;
  String description;
  String imageUrl;
  double price;
  double? discountPrice;
  String category;
  int stock;
  bool isAvailable;
  bool isOutOfStock;
  bool isPopular;
  int prepMinutes;
  String? localImagePath;
  List<int>? localImageBytes;
  List<MenuExtra> extras;

  bool get effectivelyAvailable => isAvailable && !isOutOfStock && stock > 0;
}

class BusinessNotification {
  BusinessNotification({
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

class BusinessSalesSummary {
  const BusinessSalesSummary({
    required this.grossSales,
    required this.discounts,
    required this.refunds,
    required this.deliveryFees,
    required this.platformCommission,
    required this.netEarnings,
    required this.orderCount,
    required this.cancelledCount,
    required this.completedCount,
    required this.avgOrderValue,
    required this.byPaymentMethod,
    required this.topFoods,
  });

  final double grossSales;
  final double discounts;
  final double refunds;
  final double deliveryFees;
  final double platformCommission;
  final double netEarnings;
  final int orderCount;
  final int cancelledCount;
  final int completedCount;
  final double avgOrderValue;
  final Map<String, double> byPaymentMethod;
  final List<MapEntry<String, int>> topFoods;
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

enum ApprovalStatus { none, pending, approved, rejected }

/// Kept for older imports that referenced history kinds.
enum BusinessOrderHistoryKind { completed, rejected, cancelled }
