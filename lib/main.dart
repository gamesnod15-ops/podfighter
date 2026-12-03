import 'dart:async';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pod_fighter/screens/skins/skin_collection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:in_app_update/in_app_update.dart';
import 'screens/intro/intro_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/menu/menu_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/scores/scores_screen.dart';
import 'screens/shops/upgrade_shop_screen.dart';
import 'screens/shops/coin_shop_screen.dart';
import 'models/game_models.dart';
import 'services/storage_service.dart';
import 'screens/game/game_screen.dart';
import 'screens/profile/pod_fleet_screen.dart';
import 'screens/quests/sector_journey_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show SystemChrome, SystemUiMode;
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) await MobileAds.instance.initialize();
  // Grant daily free shield once per day on app start
  try {
    final granted = await StorageService.isShieldGrantedToday();
    if (!granted) await StorageService.setShieldGrantedToday();
  } catch (_) {}
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // In-app update kontrolü (sadece Android)
  if (!kIsWeb) {
    try {
      final updateInfo = await InAppUpdate.checkForUpdate();
      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        // Immediate update (zorunlu güncelleme gibi)
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      // Hata olursa kullanıcıya göster
      runApp(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AlertDialog(
                title: Text('Güncelleme Hatası'),
                content: Text(
                  'Güncelleme kontrolü sırasında bir hata oluştu:\n\n'
                  '${e.toString()}',
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        runApp(PodFighterApp(isFirstLaunch: false)),
                    child: Text('Devam Et'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return;
    }
  }

  final prefs = await SharedPreferences.getInstance();
  // İlk açılış kontrolü
  bool isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;
  if (isFirstLaunch) {
    await prefs.setBool('isFirstLaunch', false);
  }
  runApp(PodFighterApp(isFirstLaunch: isFirstLaunch));
}

Future<Map<String, dynamic>> _loadCoinAndGoalData() async {
  final totalCoins = await StorageService.getSpaceCoins();
  final upgradeLevel = await StorageService.getGoalUpgradeLevel();
  final currentGoalKm = await StorageService.getCurrentGoalKm();

  final coinSystem = SpaceCoinSystem(totalCoins: totalCoins);
  final goalSystem = DistanceGoalSystem(
    upgradeLevel: upgradeLevel,
    currentGoalKm: currentGoalKm,
  );

  return {'coinSystem': coinSystem, 'goalSystem': goalSystem};
}

class PodFighterApp extends StatelessWidget {
  final bool isFirstLaunch;
  const PodFighterApp({super.key, required this.isFirstLaunch});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pod Fighter',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback:
          (Locale? deviceLocale, Iterable<Locale> supportedLocales) {
            if (deviceLocale?.countryCode?.toUpperCase() == 'TR') {
              return const Locale('tr');
            }
            if (deviceLocale == null) return supportedLocales.first;
            for (var locale in supportedLocales) {
              if (locale.languageCode == deviceLocale.languageCode) {
                return deviceLocale;
              }
            }
            return supportedLocales.first;
          },
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        scaffoldBackgroundColor: Color(0xFF0A0E27),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => IntroScreen(
          onIntroComplete: () {
            Navigator.of(context).pushReplacementNamed('/splash');
          },
        ),
        '/splash': (context) => SplashScreen(
          onSplashComplete: () {
            if (isFirstLaunch) {
              Navigator.of(
                context,
                rootNavigator: true,
              ).pushReplacementNamed('/game_screen');
            } else {
              Navigator.of(
                context,
                rootNavigator: true,
              ).pushReplacementNamed('/menu');
            }
          },
        ),
        '/menu': (context) => const MenuScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/scores': (context) => const ScoresScreen(),
        '/upgrade_shop': (context) {
          return FutureBuilder<Map<String, dynamic>>(
            future: _loadCoinAndGoalData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final coinSystem =
                  snapshot.data?['coinSystem'] as SpaceCoinSystem? ??
                  SpaceCoinSystem();
              final goalSystem =
                  snapshot.data?['goalSystem'] as DistanceGoalSystem? ??
                  DistanceGoalSystem();
              return UpgradeShopScreen(
                coinSystem: coinSystem,
                goalSystem: goalSystem,
              );
            },
          );
        },
        '/coin_shop': (context) {
          return FutureBuilder<Map<String, dynamic>>(
            future: _loadCoinAndGoalData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final coinSystem =
                  snapshot.data?['coinSystem'] as SpaceCoinSystem? ??
                  SpaceCoinSystem();
              return CoinShopScreen(coinSystem: coinSystem, onPurchase: () {});
            },
          );
        },
        '/game_screen': (context) {
          return FutureBuilder<Map<String, dynamic>>(
            future: _loadCoinAndGoalData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final goalSystem =
                  snapshot.data?['goalSystem'] as DistanceGoalSystem? ??
                  DistanceGoalSystem();
              return GameScreen(goalSystem: goalSystem);
            },
          );
        },
        '/skin_collection': (context) => const SkinCollectionScreen(),
        '/pod_fleet': (context) => const PodFleetScreen(),
        '/sector_journey': (context) => const SectorJourneyScreen(),
      },
    );
  }
}
