import 'package:flutter_test/flutter_test.dart';

import 'package:koko_delivery/models/driver_models.dart';
import 'package:koko_delivery/providers/driver_provider.dart';

void main() {
  group('DriverStatusTransitions', () {
    test('accepted → arrived restaurant only', () {
      expect(
        DriverStatusTransitions.canTransition(
          DeliveryStatus.accepted,
          DeliveryStatus.arrivedRestaurant,
        ),
        isTrue,
      );
      expect(
        DriverStatusTransitions.canTransition(
          DeliveryStatus.accepted,
          DeliveryStatus.delivered,
        ),
        isFalse,
      );
    });

    test('arrived restaurant → pickup required before on the way', () {
      expect(
        DriverStatusTransitions.canTransition(
          DeliveryStatus.arrivedRestaurant,
          DeliveryStatus.pickedUp,
        ),
        isTrue,
      );
      expect(
        DriverStatusTransitions.canTransition(
          DeliveryStatus.arrivedRestaurant,
          DeliveryStatus.onTheWay,
        ),
        isFalse,
      );
    });
  });

  group('offer privacy', () {
    test('hides customer phone before pickup', () {
      final job = DeliveryJob(
        id: '1',
        orderNumber: '#1',
        restaurantName: 'Secha Kitchen',
        pickupAddress: 'Secha',
        dropoffArea: 'Secha',
        dropoffAddress: 'Secha · delivery area',
        feeEtb: 80,
        distanceKm: 2,
        etaMinutes: 20,
        pickup: DriverProvider.arbaMinchCenter,
        dropoff: DriverProvider.arbaMinchCenter,
        status: DeliveryStatus.offered,
      );
      expect(job.canShowCustomerPhone, isFalse);
      expect(job.customerDisplay, contains('Secha'));
    });
  });

  group('DriverProvider local claim', () {
    test('decline removes offer', () async {
      final driver = DriverProvider();
      // Force online for deterministic tests (bypass GPS gate).
      // ignore: invalid_use_of_visible_for_testing_member
      driver.debugForceOnline(true);
      expect(driver.availableOffers, isNotEmpty);
      final id = driver.availableOffers.first.id;
      final err = await driver.declineOffer(id);
      expect(err, isNull);
      expect(driver.availableOffers.any((o) => o.id == id), isFalse);
    });

    test('claim then second claim blocked', () async {
      final driver = DriverProvider();
      driver.debugForceOnline(true);
      final first = driver.availableOffers.first.id;
      expect(await driver.claimOffer(first), isNull);
      expect(driver.activeDelivery, isNotNull);
      if (driver.availableOffers.isNotEmpty) {
        final second = await driver.claimOffer(driver.availableOffers.first.id);
        expect(second, isNotNull);
      }
    });

    test('POD required for flagged job', () async {
      final driver = DriverProvider();
      driver.debugForceOnline(true);
      final offer = driver.availableOffers.firstWhere((o) => o.id == 'req_1');
      await driver.claimOffer(offer.id);
      driver.advanceStatus(DeliveryStatus.arrivedRestaurant);
      driver.advanceStatus(DeliveryStatus.pickedUp);
      driver.advanceStatus(DeliveryStatus.onTheWay);
      expect(driver.activeDelivery?.requiresPod, isTrue);
      expect(driver.markDelivered(), isNotNull);
      expect(driver.markDelivered(deliveryPin: '0000'), isNotNull);
      expect(driver.markDelivered(deliveryPin: '1234'), isNull);
      expect(driver.activeDelivery, isNull);
    });
  });
}
