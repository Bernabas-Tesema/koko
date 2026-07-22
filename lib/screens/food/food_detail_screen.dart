import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';

class FoodDetailScreen extends StatefulWidget {
  const FoodDetailScreen({super.key, required this.foodId});

  final String foodId;

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);
  static const Color _inputFill = Color(0xFFF3F3F3);

  final Set<String> _selectedAddons = {};
  int _spicyLevel = 1;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final food = MockData.foodById(widget.foodId);
    if (food == null) {
      return const Scaffold(body: Center(child: Text('Food not found')));
    }

    final favorites = context.watch<FavoritesProvider>();
    final addonTotal = food.addons
        .where((a) => _selectedAddons.contains(a.id))
        .fold(0.0, (sum, a) => sum + a.price);
    final total = (food.price + addonTotal) * _quantity;

    final extraCheese = food.addons.where((a) => a.name.toLowerCase().contains('cheese'));
    final extraSauce = food.addons.where((a) => a.name.toLowerCase().contains('sauce'));

    return Scaffold(
      backgroundColor: _background,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      Hero(
                        tag: 'food-image-${food.id}',
                        child: SizedBox(
                          height: 320,
                          width: double.infinity,
                          child: Image.network(
                            food.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(color: _orange),
                          ),
                        ),
                      ),
                      Positioned(
                        top: MediaQuery.paddingOf(context).top + 8,
                        left: 12,
                        right: 12,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _CircleBtn(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            _CircleBtn(
                              icon: favorites.isFoodFavorite(food.id)
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              iconColor: favorites.isFoodFavorite(food.id)
                                  ? const Color(0xFFEF4444)
                                  : _textPrimary,
                              onTap: () => favorites.toggleFood(food.id),
                              animated: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: _background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  food.name,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: _textPrimary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                'ETB ${food.price.toInt()}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: _orange,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            food.description,
                            style: GoogleFonts.plusJakartaSans(
                              color: _textSecondary,
                              fontSize: 14,
                              height: 1.55,
                            ),
                          ),
                          if (food.ingredients.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            Text(
                              'Ingredients',
                              style: GoogleFonts.plusJakartaSans(
                                color: _textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: food.ingredients.map((item) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: const Color(0xFFE8E8E8)),
                                  ),
                                  child: Text(
                                    item,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: _textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text(
                            'Customization',
                            style: GoogleFonts.plusJakartaSans(
                              color: _textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _CustomizationCard(
                            children: [
                              if (extraCheese.isNotEmpty)
                                _AddonTile(
                                  title: 'Extra Cheese',
                                  price: extraCheese.first.price,
                                  selected: _selectedAddons.contains(extraCheese.first.id),
                                  onTap: () {
                                    setState(() {
                                      final id = extraCheese.first.id;
                                      if (_selectedAddons.contains(id)) {
                                        _selectedAddons.remove(id);
                                      } else {
                                        _selectedAddons.add(id);
                                      }
                                    });
                                  },
                                ),
                              if (extraSauce.isNotEmpty)
                                _AddonTile(
                                  title: 'Extra Sauce',
                                  price: extraSauce.first.price,
                                  selected: _selectedAddons.contains(extraSauce.first.id),
                                  onTap: () {
                                    setState(() {
                                      final id = extraSauce.first.id;
                                      if (_selectedAddons.contains(id)) {
                                        _selectedAddons.remove(id);
                                      } else {
                                        _selectedAddons.add(id);
                                      }
                                    });
                                  },
                                ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Spicy Level',
                                      style: GoogleFonts.plusJakartaSans(
                                        color: _textPrimary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: List.generate(3, (index) {
                                        final level = index + 1;
                                        final selected = _spicyLevel == level;
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 10),
                                          child: GestureDetector(
                                            onTap: () => setState(() => _spicyLevel = level),
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 180),
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                              decoration: BoxDecoration(
                                                color: selected ? _orange : _inputFill,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                level == 1 ? 'Mild' : level == 2 ? 'Medium' : 'Hot',
                                                style: GoogleFonts.plusJakartaSans(
                                                  color: selected ? Colors.white : _textSecondary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Text(
                                'Quantity',
                                style: GoogleFonts.plusJakartaSans(
                                  color: _textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x14000000),
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                                      icon: const Icon(Icons.remove_rounded),
                                    ),
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 180),
                                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                                      child: Text(
                                        '$_quantity',
                                        key: ValueKey(_quantity),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => setState(() => _quantity++),
                                      icon: const Icon(Icons.add_rounded),
                                      color: _orange,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    context.read<CartProvider>().addItem(
                          food,
                          quantity: _quantity,
                          addonIds: _selectedAddons.toList(),
                          spicyLevel: _spicyLevel,
                        );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Added to cart · ETB ${total.toInt()}',
                          style: GoogleFonts.plusJakartaSans(),
                        ),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: _textPrimary,
                      ),
                    );
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Add to Cart · ETB ${total.toInt()}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.iconColor = const Color(0xFF222222),
    this.animated = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, size: 18, color: iconColor);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: animated
            ? AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                child: KeyedSubtree(key: ValueKey(icon), child: iconWidget),
              )
            : iconWidget,
      ),
    );
  }
}

class _CustomizationCard extends StatelessWidget {
  const _CustomizationCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _AddonTile extends StatelessWidget {
  const _AddonTile({
    required this.title,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final double price;
  final bool selected;
  final VoidCallback onTap;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: selected ? _orange : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected ? _orange : const Color(0xFFD0D0D0),
                  width: 1.5,
                ),
              ),
              child: selected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '+ ETB ${price.toInt()}',
              style: GoogleFonts.plusJakartaSans(
                color: _textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
