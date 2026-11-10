import '../../providers/business_provider.dart';
import '../../providers/driver_provider.dart';

/// Connects one order across the customer, the restaurant kitchen, and the driver.
class OrderBridge {
  OrderBridge._();

  static void link(BusinessProvider business, DriverProvider driver) {
    business.onReadyForDriver = (order) {
      final cash = order.paymentMethod.toLowerCase().contains('cash');
      driver.offerFromRestaurant(
        id: order.id,
        orderNumber: order.orderNumber,
        restaurantName: order.restaurantLabel,
        pickupAddress: order.pickupAddress,
        dropoffAddress: order.deliveryAddress,
        customerName: order.customerName,
        customerPhone: order.customerPhone,
        restaurantPhone: business.phone,
        notes: order.notes,
        feeEtb: order.deliveryFee <= 0 ? 40 : order.deliveryFee,
        cashToCollect: cash ? order.total : 0,
        pickup: order.restaurantLatLng,
        dropoff: order.customerLatLng,
        items: [
          for (final item in order.items)
            DeliveryLineItem(name: item.name, quantity: item.quantity),
        ],
      );
    };
    driver.onJobChanged = business.applyDriverProgress;
  }
}
