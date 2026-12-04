import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/mock_data.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/food_widgets.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final foods = MockData.foods
        .where((f) => favorites.isFoodFavorite(f.id))
        .toList();
    final restaurants = MockData.restaurants
        .where((r) => favorites.isRestaurantFavorite(r.id))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('Favorites')),
        backgroundColor: AppColors.background,
      ),
      body: foods.isEmpty && restaurants.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 56,
                    color: AppColors.textHint.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('No favorites yet'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('Tap the heart on dishes you love'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 180,
                    child: PrimaryButton(
                      label: tr('Explore'),
                      height: 48,
                      onPressed: () => context.go('/home'),
                    ),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              children: [
                if (foods.isNotEmpty) ...[
                  Text(
                    tr('Favorite dishes'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  ...foods.map((f) => SearchResultCard(food: f)),
                ],
                if (restaurants.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    tr('Favorite restaurants'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  ...restaurants.map((r) => RestaurantCard(restaurant: r)),
                ],
              ],
            ),
    );
  }
}
