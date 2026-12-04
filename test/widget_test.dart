import 'package:flutter_test/flutter_test.dart';
import 'package:koko_delivery/core/api/api_client.dart';
import 'package:koko_delivery/core/i18n/am.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/models/models.dart';
import 'package:koko_delivery/providers/app_providers.dart';

FoodItem _food(String id, String restaurant, double price) => FoodItem(
      id: id,
      restaurantId: restaurant,
      name: 'Food $id',
      description: '',
      imageUrl: '',
      price: price,
      rating: 4.5,
      deliveryTimeMin: 20,
      category: 'c',
    );

void main() {
  test('tr fills placeholders and falls back to English', () {
    expect(tr('Hungry, {name}?', {'name': 'Abel'}), 'Hungry, Abel?');
    expect(tr('Some untranslated text'), 'Some untranslated text');
    expect(amharic['Checkout'], isNotEmpty);
  });

  test('money formats thousands', () {
    expect(money(1250), 'ETB 1,250');
    expect(money(99.5), 'ETB 99.50');
  });

  test('DRF decimals parse from strings', () {
    expect(asDouble('250.00'), 250);
    expect(asInt('3'), 3);
    expect(asDouble(null), isNull);
  });

  test('a basket holds one restaurant at a time', () {
    final cart = CartProvider();
    expect(cart.addItem(_food('1', 'r1', 100)), isFalse);
    expect(cart.addItem(_food('2', 'r1', 50), quantity: 2), isFalse);
    expect(cart.subtotal, 200);
    expect(cart.addItem(_food('3', 'r2', 80)), isTrue);
    expect(cart.items.length, 1);
    expect(cart.restaurantId, 'r2');
  });
}
