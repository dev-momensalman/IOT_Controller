import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/bluetooth_service.dart';
import 'providers/controller_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/controller_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase Analytics & Crashlytics (linked with AdMob)
  await AnalyticsService.initialize();
  // Initialize UMP Consent & Google Mobile Ads before loading ads
  await AdService.initialize();

  // Lock to portrait orientation & enable Android 15+ Edge-to-Edge
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));

  runApp(const RcControllerApp());
}

class RcControllerApp extends StatefulWidget {
  const RcControllerApp({super.key});

  @override
  State<RcControllerApp> createState() => _RcControllerAppState();
}

class _RcControllerAppState extends State<RcControllerApp> {
  late final BluetoothService _btService;

  @override
  void initState() {
    super.initState();
    _btService = BluetoothService();
  }

  @override
  void dispose() {
    _btService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<BluetoothService>.value(value: _btService),
        ChangeNotifierProvider<ControllerProvider>(
          create: (_) => ControllerProvider(btService: _btService),
        ),
      ],
      child: MaterialApp(
        title: 'Arduino Bluetooth Car (RC)',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        navigatorObservers: [
          if (AnalyticsService.observer != null) AnalyticsService.observer!,
        ],
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/onboarding': (context) => const OnboardingScreen(),
          '/controller': (context) => const ControllerScreen(),
        },
      ),
    );
  }
}
