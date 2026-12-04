import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/i18n/l10n.dart';
import '../../core/navigation/app_transitions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../providers/catalog_provider.dart';
import '../../repositories/customer_repository.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/koko_ui.dart';
import '../food/food_detail_screen.dart';
import '../notifications/notification_screen.dart';
import '../orders/live_order_screen.dart';
import '../profile/addresses_screen.dart';
import '../restaurants/restaurant_listing_screen.dart';
import '../restaurants/restaurant_profile_screen.dart';
import '../search/search_page.dart';
import 'category_foods_screen.dart';

enum _Filter { all, offers, fast, topRated, freeDelivery }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _bannerController = PageController(viewportFraction: 0.9);
  Timer? _bannerTimer;
  int _banner = 0;
  _Filter _filter = _Filter.all;
  Map<String, dynamic>? _activeOrder;
  String? _address;

  @override
  void initState() {
    super.initState();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      _bannerController.animateToPage(
        (_banner + 1) % 3,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadActiveOrder());
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _loadActiveOrder() async {
    if (!context.read<AuthProvider>().isRemote) return;
    try {
      final repo = CustomerRepository();
      repo.addresses().then((list) {
        final def = list.where((a) => a['is_default'] == true).firstOrNull ?? list.firstOrNull;
        if (mounted && def != null) setState(() => _address = '${def['address_line']}');
      }, onError: (_) {});
      final orders = await repo.orders();
      const done = {'delivered', 'cancelled', 'rejected'};
      final active = orders.where((o) => !done.contains(o['status'])).firstOrNull;
      if (mounted) setState(() => _activeOrder = active);
    } catch (_) {}
  }

  Future<void> _refresh() async {
    await Future.wait([context.read<CatalogProvider>().load(force: true), _loadActiveOrder()]);
  }

  List<Restaurant> _filtered(List<Restaurant> all) {
    final list = [...all];
    switch (_filter) {
      case _Filter.offers:
        final withDeals = MockData.foods.where((f) => f.originalPrice != null).map((f) => f.restaurantId).toSet();
        list.retainWhere((r) => withDeals.contains(r.id) || r.freeDelivery);
      case _Filter.fast:
        list.retainWhere((r) => r.deliveryTimeMin <= 30);
      case _Filter.topRated:
        list.retainWhere((r) => r.rating >= 4.5);
      case _Filter.freeDelivery:
        list.retainWhere((r) => r.freeDelivery || r.deliveryFee == 0);
      case _Filter.all:
        break;
    }
    // Open restaurants first, then by rating.
    list.sort((a, b) {
      if (a.isOpen != b.isOpen) return a.isOpen ? -1 : 1;
      return b.rating.compareTo(a.rating);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<CatalogProvider>();
    final l10n = context.watch<L10n>();
    final auth = context.watch<AuthProvider>();
    final restaurants = _filtered(MockData.restaurants);
    final featured = MockData.restaurants.where((r) => r.isFeatured || r.rating >= 4.6).take(8).toList();
    final popular = MockData.foods.where((f) => f.isPopular && f.isAvailable).take(10).toList();
    final firstName = auth.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ---------------------------------------------- header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => context.pushFadeSlide(const AddressesScreen()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr('Deliver now'), style: KText.muted(12)),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _address ?? MockData.user.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: KText.title(),
                                      ),
                                    ),
                                    const Icon(Icons.keyboard_arrow_down_rounded),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      KLanguageSwitch(
                        isAmharic: l10n.isAmharic,
                        onChanged: (code) => l10n.setLanguage(code, context: context),
                      ),
                      IconButton(
                        onPressed: () => context.pushFadeSlide(const NotificationScreen()),
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              if (firstName.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Text(tr('Hungry, {name}?', {'name': firstName}), style: KText.h1()),
                  ),
                ),
              // ---------------------------------------------- search
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Material(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.pushFadeSlide(const SearchPage()),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded),
                            const SizedBox(width: 10),
                            Text(tr('Food, groceries, restaurants'), style: KText.muted(15)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // ---------------------------------------------- active order
              if (_activeOrder != null) SliverToBoxAdapter(child: _activeOrderCard(_activeOrder!)),
              // ---------------------------------------------- categories
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 104,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                    scrollDirection: Axis.horizontal,
                    itemCount: MockData.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final c = MockData.categories[i];
                      return GestureDetector(
                        onTap: () => context.pushFadeSlide(CategoryFoodsScreen(category: c)),
                        child: SizedBox(
                          width: 66,
                          child: Column(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: const BoxDecoration(color: AppColors.canvas, shape: BoxShape.circle),
                                clipBehavior: Clip.antiAlias,
                                child: NetworkFoodImage(url: c.imageUrl, width: 58, height: 58),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                CatalogProvider.categoryName(c.id) == c.id ? tr(c.name) : CatalogProvider.categoryName(c.id),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.style(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // ---------------------------------------------- filters
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 56,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final f in _Filter.values) ...[
                        KPill(
                          label: _filterLabel(f),
                          icon: _filterIcon(f),
                          dense: true,
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              // ---------------------------------------------- promos
              SliverToBoxAdapter(child: _promos()),
              // ---------------------------------------------- featured
              if (_filter == _Filter.all && featured.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: KSectionTitle(
                    tr('Featured on KOKO'),
                    action: tr('See all'),
                    onAction: () => context.pushFadeSlide(const RestaurantListingScreen()),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 226,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: featured.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(width: 280, child: RestaurantCard(restaurant: featured[i], compact: true)),
                    ),
                  ),
                ),
              ],
              // ---------------------------------------------- popular dishes
              if (_filter == _Filter.all && popular.isNotEmpty) ...[
                SliverToBoxAdapter(child: KSectionTitle(tr('Popular near you'))),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 214,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: popular.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _DishCard(food: popular[i]),
                    ),
                  ),
                ),
              ],
              // ---------------------------------------------- all restaurants
              SliverToBoxAdapter(
                child: KSectionTitle(
                  _filter == _Filter.all ? tr('All restaurants') : _filterLabel(_filter),
                ),
              ),
              if (restaurants.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Text(tr('Nothing matches this filter yet.'), style: KText.muted())),
                  ),
                ),
              SliverList.separated(
                itemCount: restaurants.length,
                separatorBuilder: (_, __) => const SizedBox(height: 20),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: RestaurantCard(restaurant: restaurants[i]),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 140)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeOrderCard(Map<String, dynamic> o) {
    final status = '${o['status']}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Material(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await context.pushFadeSlide(LiveOrderScreen(orderId: '${o['id']}'));
            _loadActiveOrder();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.delivery_dining_rounded, color: Colors.black),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(statusLabel(status), style: KText.title(Colors.white)),
                      const SizedBox(height: 2),
                      Text(
                        '${o['restaurant_name'] ?? ''} · ${o['order_number'] ?? ''}',
                        style: AppText.style(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(tr('Track'), style: KText.title(AppColors.primary)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _promos() {
    final promos = [
      (tr('20% off your first order'), tr('Use code KOKO20 at checkout'), const Color(0xFF06C167), Colors.black,
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=400&fit=crop'),
      (tr('Fresh fish from Lake Chamo'), tr('Grilled, fried or in a rich wat'), const Color(0xFF000000), Colors.white,
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=600&h=400&fit=crop'),
      (tr('Pay safely with Chapa'), tr('telebirr, CBE Birr, cards and more'), const Color(0xFFFFC043), Colors.black,
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=600&h=400&fit=crop'),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 140,
        child: PageView.builder(
          controller: _bannerController,
          itemCount: promos.length,
          onPageChanged: (i) => setState(() => _banner = i),
          itemBuilder: (_, i) {
            final (title, sub, bg, fg, img) = promos[i];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Container(
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(tr(title),
                                maxLines: 2,
                                style: AppText.style(color: fg, fontSize: 18, fontWeight: FontWeight.w800, height: 1.15)),
                            const SizedBox(height: 6),
                            Text(sub,
                                maxLines: 2,
                                style: AppText.style(color: fg.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(flex: 4, child: NetworkFoodImage(url: img, height: 140)),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _filterLabel(_Filter f) => switch (f) {
        _Filter.all => tr('All'),
        _Filter.offers => tr('Offers'),
        _Filter.fast => tr('Under 30 min'),
        _Filter.topRated => tr('Top rated'),
        _Filter.freeDelivery => tr('Free delivery'),
      };

  IconData? _filterIcon(_Filter f) => switch (f) {
        _Filter.all => null,
        _Filter.offers => Icons.local_offer_outlined,
        _Filter.fast => Icons.bolt_rounded,
        _Filter.topRated => Icons.star_rounded,
        _Filter.freeDelivery => Icons.delivery_dining_outlined,
      };
}

/// Big image restaurant card used on home and listings.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({super.key, required this.restaurant, this.compact = false});

  final Restaurant restaurant;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final fav = context.watch<FavoritesProvider>();
    final isFav = fav.isRestaurantFavorite(r.id);
    final fee = r.freeDelivery || r.deliveryFee == 0 ? tr('Free delivery') : tr('{fee} delivery', {'fee': money(r.deliveryFee)});
    return GestureDetector(
      onTap: () => context.pushFadeSlide(RestaurantProfileScreen(restaurantId: r.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: compact ? 16 / 8.5 : 16 / 8,
                child: NetworkFoodImage(url: r.imageUrl, borderRadius: BorderRadius.circular(14)),
              ),
              if (!r.isOpen)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(tr('Closed now'), style: KText.title(Colors.white)),
                  ),
                ),
              if (r.freeDelivery && r.isOpen)
                Positioned(left: 10, top: 10, child: KBadge(tr('Free delivery'), tone: KTone.good)),
              Positioned(
                right: 6,
                top: 6,
                child: IconButton(
                  onPressed: () => fav.toggleRestaurant(r.id),
                  icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KText.title()),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(999)),
                child: Text(r.rating.toStringAsFixed(1), style: KText.label()),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '$fee · ${tr('{min}–{max} min', {'min': r.deliveryTimeMin, 'max': r.deliveryTimeMin + 10})}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KText.muted(13),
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
    return GestureDetector(
      onTap: () => context.pushFadeSlide(FoodDetailScreen(foodId: food.id)),
      child: SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                NetworkFoodImage(url: food.imageUrl, width: 150, height: 130, borderRadius: BorderRadius.circular(14)),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        final replaced = context.read<CartProvider>().addItem(food);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              replaced
                                  ? tr('New basket started for {restaurant}', {'restaurant': restaurant?.name ?? ''})
                                  : tr('{name} added to cart', {'name': food.name}),
                            ),
                          ),
                        );
                      },
                      child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add_rounded, size: 22)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(food.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KText.title()),
            Text(
              '${money(food.price)} · ${restaurant?.name ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KText.muted(12),
            ),
          ],
        ),
      ),
    );
  }
}
