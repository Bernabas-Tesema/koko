import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/state_widgets.dart';
import '../cart/cart_screen.dart';
import '../food/food_detail_screen.dart';

class RestaurantProfileScreen extends StatefulWidget {
  const RestaurantProfileScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<RestaurantProfileScreen> createState() => _RestaurantProfileScreenState();
}

class _RestaurantProfileScreenState extends State<RestaurantProfileScreen>
    with SingleTickerProviderStateMixin {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  late final TabController _tabController;
  static const _tabs = ['Popular', 'Breakfast', 'Lunch', 'Dinner', 'Drinks'];
  static const _mealKeys = ['popular', 'breakfast', 'lunch', 'dinner', 'drinks'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshMenu() async {
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = MockData.restaurantById(widget.restaurantId);
    if (restaurant == null) {
      return const Scaffold(body: Center(child: Text('Restaurant not found')));
    }

    final cart = context.watch<CartProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final foods = MockData.foodsByRestaurantAndMeal(
      restaurant.id,
      _mealKeys[_tabController.index],
    );

    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          RefreshIndicator(
            color: _orange,
            onRefresh: _refreshMenu,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Hero(
                        tag: 'restaurant-image-${restaurant.id}',
                        child: SizedBox(
                          height: 220,
                          width: double.infinity,
                          child: Image.network(
                            restaurant.imageUrl,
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
                            _RoundIconButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            _RoundIconButton(
                              icon: favorites.isRestaurantFavorite(restaurant.id)
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              iconColor: favorites.isRestaurantFavorite(restaurant.id)
                                  ? const Color(0xFFEF4444)
                                  : _textPrimary,
                              onTap: () => favorites.toggleRestaurant(restaurant.id),
                              animateIcon: true,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 20,
                        bottom: -36,
                        child: Hero(
                          tag: 'restaurant-logo-${restaurant.id}',
                          child: Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.network(
                                restaurant.logoUrl ?? restaurant.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: Colors.white,
                                  child: const Icon(Icons.storefront, color: _orange),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          restaurant.name,
                          style: GoogleFonts.plusJakartaSans(
                            color: _textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          restaurant.cuisine,
                          style: GoogleFonts.plusJakartaSans(
                            color: _textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _InfoPill(
                              icon: Icons.star_rounded,
                              iconColor: const Color(0xFFFBBF24),
                              label: restaurant.rating.toStringAsFixed(1),
                            ),
                            _InfoPill(
                              icon: Icons.access_time_rounded,
                              label: '${restaurant.deliveryTimeMin} min',
                            ),
                            _InfoPill(
                              icon: Icons.near_me_outlined,
                              label: '${restaurant.distanceKm} km',
                            ),
                            _InfoPill(
                              icon: Icons.circle,
                              iconColor: restaurant.isOpen
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFFEF4444),
                              label: restaurant.isOpen ? 'Open' : 'Closed',
                              highlight: restaurant.isOpen,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabHeaderDelegate(tabController: _tabController, tabs: _tabs),
                ),
                if (foods.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppEmptyState(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'No Food Yet',
                      message: 'This menu section will fill up with something delicious soon.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, cart.itemCount > 0 ? 100 : 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final food = foods[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _MenuFoodCard(
                              food: food,
                              onTap: () => context.pushScaleFade(FoodDetailScreen(foodId: food.id)),
                              onAdd: () {
                                context.read<CartProvider>().addItem(food);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${food.name} added',
                                      style: GoogleFonts.plusJakartaSans(),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: _textPrimary,
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                        childCount: foods.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (cart.itemCount > 0)
            Positioned(
              left: 20,
              right: 20,
              bottom: 20 + MediaQuery.paddingOf(context).bottom,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => context.pushFadeSlide(const CartScreen()),
                  borderRadius: BorderRadius.circular(16),
                  child: Ink(
                    height: 58,
                    decoration: BoxDecoration(
                      color: _orange,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40F59E0B),
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          AnimatedScale(
                            scale: 1,
                            duration: const Duration(milliseconds: 260),
                            child: Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${cart.itemCount}',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'View Cart',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'ETB ${cart.total.toInt()}',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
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

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.iconColor = const Color(0xFF222222),
    this.animateIcon = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;
  final bool animateIcon;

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
        child: animateIcon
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

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    this.iconColor,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;
  final bool highlight;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? _textPrimary),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: highlight ? _orange : _textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuFoodCard extends StatelessWidget {
  const _MenuFoodCard({
    required this.food,
    required this.onTap,
    required this.onAdd,
  });

  final FoodItem food;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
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
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    food.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'ETB ${food.price.toInt()}',
                        style: GoogleFonts.plusJakartaSans(
                          color: _orange,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onAdd,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _orange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Hero(
              tag: 'food-image-${food.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  food.imageUrl,
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 96,
                    height: 96,
                    color: const Color(0xFFF3F3F3),
                    child: const Icon(Icons.fastfood, color: _orange),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TabHeaderDelegate({required this.tabController, required this.tabs});

  final TabController tabController;
  final List<String> tabs;

  @override
  double get minExtent => 58;

  @override
  double get maxExtent => 58;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: const Color(0xFFF8F8F8),
      padding: const EdgeInsets.only(top: 12),
      child: TabBar(
        controller: tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: const Color(0xFFF59E0B),
        unselectedLabelColor: const Color(0xFF666666),
        indicatorColor: const Color(0xFFF59E0B),
        indicatorWeight: 3,
        labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 14),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500, fontSize: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) => true;
}
