import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/i18n/l10n.dart';
import 'core/orders/order_bridge.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'providers/business_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/driver_provider.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  await L10n.instance.load();
  runApp(const KokoDeliveryApp());
}

class KokoDeliveryApp extends StatefulWidget {
  const KokoDeliveryApp({super.key});

  @override
  State<KokoDeliveryApp> createState() => _KokoDeliveryAppState();
}

class _KokoDeliveryAppState extends State<KokoDeliveryApp> {
  late final BusinessProvider _business;
  late final DriverProvider _driver;

  @override
  void initState() {
    super.initState();
    _business = BusinessProvider();
    _driver = DriverProvider();
    OrderBridge.link(_business, _driver);
  }

  @override
  void dispose() {
    _business.dispose();
    _driver.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider.value(value: L10n.instance),
        ChangeNotifierProvider.value(value: _business),
        ChangeNotifierProvider.value(value: _driver),
      ],
      child: Consumer<L10n>(
        builder: (context, l10n, _) => MaterialApp(
          title: 'KOKO Delivery',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const SplashScreen(),
        ),
      ),
    );
  }
}
