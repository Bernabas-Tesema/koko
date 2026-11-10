import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../widgets/state_widgets.dart';
import '../food/food_detail_screen.dart';
import '../home/category_foods_screen.dart';
import '../restaurants/restaurant_profile_screen.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  late final TextEditingController _controller;
  String _selectedChip = '';
  final List<String> _recent = List.from(MockData.recentSearches);

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _query => _controller.text.trim();

  bool get _hasQuery => _query.isNotEmpty;

  List<Restaurant> get _restaurants => MockData.searchRestaurants(_query);

  List<FoodItem> get _foods => MockData.searchFoods(_query);

  void _applyQuery(String value) {
    setState(() {
      _controller.text = value;
      _selectedChip = value;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
      if (value.isNotEmpty && !_recent.contains(value)) {
        _recent.insert(0, value);
        if (_recent.length > 6) _recent.removeLast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                    color: _textPrimary,
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: _applyQuery,
                        style: GoogleFonts.plusJakartaSans(
                          color: _textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search food or restaurants...',
                          hintStyle: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFF9E9E9E),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF9E9E9E),
                          ),
                          suffixIcon: _hasQuery
                              ? IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _controller.clear();
                                      _selectedChip = '';
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Color(0xFF9E9E9E),
                                  ),
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _hasQuery ? _buildResults() : _buildDiscovery(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscovery() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          'Popular searches',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: MockData.popularSearches.map((item) {
            final selected = _selectedChip == item;
            return GestureDetector(
              onTap: () => _applyQuery(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected ? _orange : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: selected ? _orange : const Color(0xFFE8E8E8),
                  ),
                ),
                child: Text(
                  item,
                  style: GoogleFonts.plusJakartaSans(
                    color: selected ? Colors.white : _textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 28),
        Text(
          'Recent searches',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ..._recent.map((item) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history_rounded, color: Color(0xFF9E9E9E)),
            title: Text(
              item,
              style: GoogleFonts.plusJakartaSans(
                color: _textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(
              Icons.north_west_rounded,
              size: 18,
              color: Color(0xFF9E9E9E),
            ),
            onTap: () => _applyQuery(item),
          );
        }),
        const SizedBox(height: 16),
        Text(
          'Categories',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: MockData.categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.9,
          ),
          itemBuilder: (context, index) {
            final category = MockData.categories[index];
            return GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CategoryFoodsScreen(category: category),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          category.imageUrl,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFFFF3E0),
                            child: const Icon(Icons.fastfood, color: _orange),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        color: _textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        Text(
          'Restaurant suggestions',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        ...MockData.restaurants.take(3).map(_restaurantTile),
        const SizedBox(height: 20),
        Text(
          'Food suggestions',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: MockData.popularFoods.take(4).length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, index) {
            final food = MockData.popularFoods[index];
            return _FoodSuggestionCard(
              food: food,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FoodDetailScreen(foodId: food.id),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildResults() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      physics: const BouncingScrollPhysics(),
      children: [
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: MockData.searchChips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final chip = MockData.searchChips[index];
              final selected =
                  _selectedChip.toLowerCase() == chip.toLowerCase() ||
                      _query.toLowerCase() == chip.toLowerCase();
              return GestureDetector(
                onTap: () => _applyQuery(chip),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? _orange : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected ? _orange : const Color(0xFFE8E8E8),
                    ),
                  ),
                  child: Text(
                    chip,
                    style: GoogleFonts.plusJakartaSans(
                      color: selected ? Colors.white : _textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Restaurants',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (_restaurants.isEmpty && _foods.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No Search Results',
              message:
                  'We could not find matching dishes or restaurants. Try another tasty keyword.',
            ),
          )
        else if (_restaurants.isEmpty)
          Text(
            'No restaurants found',
            style: GoogleFonts.plusJakartaSans(color: _textSecondary),
          )
        else
          ..._restaurants.map(_restaurantTile),
        const SizedBox(height: 20),
        Text(
          'Foods',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (_restaurants.isEmpty && _foods.isEmpty)
          const SizedBox.shrink()
        else if (_foods.isEmpty)
          Text(
            'No foods found',
            style: GoogleFonts.plusJakartaSans(color: _textSecondary),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _foods.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              final food = _foods[index];
              return _FoodSuggestionCard(
                food: food,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FoodDetailScreen(foodId: food.id),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  Widget _restaurantTile(Restaurant restaurant) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                RestaurantProfileScreen(restaurantId: restaurant.id),
          ),
        );
      },
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          restaurant.imageUrl,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 52,
            height: 52,
            color: const Color(0xFFF3F3F3),
            child: const Icon(Icons.storefront, color: _orange),
          ),
        ),
      ),
      title: Text(
        restaurant.name,
        style: GoogleFonts.plusJakartaSans(
          color: _textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        '${restaurant.cuisine} · ${restaurant.rating}',
        style: GoogleFonts.plusJakartaSans(
          color: _textSecondary,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9E9E9E)),
    );
  }
}

class _FoodSuggestionCard extends StatelessWidget {
  const _FoodSuggestionCard({required this.food, required this.onTap});

  final FoodItem food;
  final VoidCallback onTap;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Image.network(
                  food.imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFFF3F3F3),
                    child: const Icon(Icons.fastfood, color: _orange),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ETB ${food.price.toInt()}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _orange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
