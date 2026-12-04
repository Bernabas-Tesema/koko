import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';

import '../../core/theme/app_colors.dart';
import '../../data/mock_data.dart';
import '../../widgets/food_widgets.dart';

class RestaurantsScreen extends StatelessWidget {
  const RestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('Restaurants')),
        backgroundColor: AppColors.background,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        physics: const BouncingScrollPhysics(),
        itemCount: MockData.restaurants.length,
        itemBuilder: (context, index) {
          return RestaurantCard(restaurant: MockData.restaurants[index]);
        },
      ),
    );
  }
}
