import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'core/orders/order_bridge.dart';
import 'providers/app_providers.dart';
import 'providers/business_provider.dart';
import 'providers/driver_provider.dart';
import 'screens/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Phone may be offline — use bundled fonts instead of fonts.gstatic.com
  GoogleFonts.config.allowRuntimeFetching = false;
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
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
        ChangeNotifierProvider.value(value: _business),
        ChangeNotifierProvider.value(value: _driver),
      ],
      child: MaterialApp(
        title: 'KOKO Delivery',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFF59E0B),
            primary: const Color(0xFFF59E0B),
          ),
          textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
