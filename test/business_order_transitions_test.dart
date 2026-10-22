import 'package:flutter_test/flutter_test.dart';

import 'package:koko_delivery/models/business_models.dart';
import 'package:koko_delivery/providers/business_provider.dart';

void main() {
  group('BusinessOrderTransitions', () {
    test('allows New → Accepted / Rejected only', () {
      expect(
        BusinessOrderTransitions.canRestaurantTransition(
          BusinessOrderStatus.neu,
          BusinessOrderStatus.accepted,
        ),
        isTrue,
      );
      expect(
        BusinessOrderTransitions.canRestaurantTransition(
          BusinessOrderStatus.neu,
          BusinessOrderStatus.rejected,
        ),
        isTrue,
      );
      expect(
        BusinessOrderTransitions.canRestaurantTransition(
          BusinessOrderStatus.neu,
          BusinessOrderStatus.preparing,
        ),
        isFalse,
      );
    });

    test('blocks restaurant from marking delivered after pickup', () {
      expect(
        BusinessOrderTransitions.canRestaurantTransition(
          BusinessOrderStatus.pickedUp,
          BusinessOrderStatus.completed,
        ),
        isFalse,
      );
      expect(
        BusinessOrderTransitions.canRestaurantTransition(
          BusinessOrderStatus.ready,
          BusinessOrderStatus.completed,
        ),
        isFalse,
      );
      expect(
        BusinessOrderTransitions.canSystemTransition(
          BusinessOrderStatus.pickedUp,
          BusinessOrderStatus.completed,
        ),
        isTrue,
      );
    });
  });

  group('BusinessProvider order workflow', () {
    late BusinessProvider biz;

    setUp(() {
      biz = BusinessProvider();
    });

    test('accept then prepare then ready', () {
      final id = biz.pendingOrders.first.id;
      expect(biz.acceptOrder(id), isNull);
      expect(biz.findOrder(id)!.status, BusinessOrderStatus.accepted);
      expect(biz.startPreparing(id), isNull);
      expect(biz.findOrder(id)!.status, BusinessOrderStatus.preparing);
      expect(biz.markReady(id), isNull);
      expect(biz.findOrder(id)!.status, BusinessOrderStatus.ready);
      expect(biz.transitionOrder(id, BusinessOrderStatus.completed), isNotNull);
    });

    test('reject requires reason', () {
      final id = biz.pendingOrders.first.id;
      expect(biz.rejectOrder(id, reason: ''), isNotNull);
      expect(biz.rejectOrder(id, reason: 'Out of stock'), isNull);
      expect(biz.findOrder(id)!.status, BusinessOrderStatus.rejected);
      expect(biz.findOrder(id)!.rejectionReason, 'Out of stock');
    });

    test('menu update changes price and category', () {
      final food = biz.menu.first;
      biz.updateFood(
        food.id,
        price: 999,
        category: 'Traditional Food',
        isOutOfStock: true,
      );
      final updated = biz.findMenu(food.id)!;
      expect(updated.price, 999);
      expect(updated.category, 'Traditional Food');
      expect(updated.isOutOfStock, isTrue);
    });

    test('sales summary separates delivery fee from net earnings', () {
      final s = biz.salesSummary(lookback: const Duration(days: 7));
      expect(s.netEarnings, lessThanOrEqualTo(s.grossSales));
      expect(s.deliveryFees, greaterThanOrEqualTo(0));
    });
  });
}
