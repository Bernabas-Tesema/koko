import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/photo_top_bar.dart';
import '../food/food_detail_screen.dart';

/// Photo list of every dish in one customer category.
class CategoryFoodsScreen extends StatefulWidget {
  const CategoryFoodsScreen({super.key, required this.category});

  final FoodCategory category;

  @override
  State<CategoryFoodsScreen> createState() => _CategoryFoodsScreenState();
}

class _CategoryFoodsScreenState extends State<CategoryFoodsScreen> {
  static const _sorts = ['Popular', 'Fastest', 'Price'];
  String _sort = 'Popular';

  List<FoodItem> get _items {
    final list = List<FoodItem>.from(MockData.foodsInCategory(widget.category));
    switch (_sort) {
      case 'Fastest':
        list.sort((a, b) => a.deliveryTimeMin.compareTo(b.deliveryTimeMin));
      case 'Price':
        list.sort((a, b) => a.price.compareTo(b.price));
      default:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                PhotoTopBar(title: widget.category.name),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                  child: SizedBox(
                    height: 188,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          widget.category.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF262626)),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x66000000)],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${items.length} dishes in Arba Minch',
                    style: AppText.style(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: const Color(0xFF222222),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Photos, prices, and delivery time for every ${widget.category.name.toLowerCase()} plate.',
                    style: AppText.style(
                      color: const Color(0xFF666666),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final sort in _sorts) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              sort,
                              style: AppText.style(
                                fontWeight: FontWeight.w800,
                                color: _sort == sort ? Colors.white : const Color(0xFF222222),
                              ),
                            ),
                            selected: _sort == sort,
                            selectedColor: const Color(0xFF06C167),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFE8E8E8)),
                            onSelected: (_) => setState(() => _sort = sort),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'No ${widget.category.name.toLowerCase()} dishes yet.',
                  style: AppText.style(fontWeight: FontWeight.w700),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _DishCard(food: items[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({required this.food});

  final FoodItem food;

  @override
  Widget build(BuildContext context) {
    final restaurant = MockData.restaurantById(food.restaurantId);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.pushScaleFade(FoodDetailScreen(foodId: food.id)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
                child: Image.network(
                  food.imageUrl,
                  width: 112,
                  height: 112,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 112,
                    height: 112,
                    color: const Color(0xFFE7F8EF),
                    child: const Icon(Icons.restaurant_rounded, color: Color(0xFF06C167)),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        food.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: const Color(0xFF222222),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        restaurant?.name ?? 'KOKO kitchen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.style(
                          color: const Color(0xFF666666),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFBBF24)),
                          Text(
                            ' ${food.rating.toStringAsFixed(1)}',
                            style: AppText.style(fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          Text(
                            '  ·  ${food.deliveryTimeMin} min',
                            style: AppText.style(
                              color: const Color(0xFF666666),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'ETB ${food.price.toStringAsFixed(0)}',
                            style: AppText.style(
                              color: const Color(0xFF06C167),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () {
                              context.read<CartProvider>().addItem(food);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${food.name} added to cart',
                                    style: AppText.style(fontWeight: FontWeight.w700),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF06C167),
                              minimumSize: const Size(64, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(
                              tr('Add'),
                              style: AppText.style(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
