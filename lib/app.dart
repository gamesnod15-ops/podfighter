import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/intro/intro_screen.dart';
import 'screens/menu/menu_screen.dart';
import 'screens/game/game_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/scores/scores_screen.dart';
import 'screens/quests/quests_screen.dart';
import 'screens/shops/upgrade_shop_screen.dart';
import 'screens/shops/coin_shop_screen.dart';
import 'screens/profile/pod_fleet_screen.dart';
import 'screens/quests/sector_journey_screen.dart';
import 'screens/skins/skin_collection_screen.dart';
import 'screens/profile/hint_screen.dart';

/// Main app widget with Riverpod support
class PodFighterApp extends ConsumerWidget {
  final bool isFirstLaunch;

  const PodFighterApp({required this.isFirstLaunch, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Sonsuz Denge',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', ''), Locale('tr', '')],
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: Colors.cyan,
        scaffoldBackgroundColor: Colors.black87,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black87,
          elevation: 0,
        ),
      ),
      initialRoute: isFirstLaunch ? '/splash' : '/menu',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/intro': (context) => const IntroScreen(),
        '/menu': (context) => const MenuScreen(),
        '/game': (context) => const GameScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/scores': (context) => const ScoresScreen(),
        '/quests': (context) => const QuestsScreen(),
        '/upgrade_shop': (context) => const UpgradeShopScreen(),
        '/coin_shop': (context) => const CoinShopScreen(),
        '/pod_fleet': (context) => const PodFleetScreen(),
        '/sector_journey': (context) => const SectorJourneyScreen(),
        '/skin_collection': (context) => const SkinCollectionScreen(),
        '/hints': (context) => const HintScreen(),
      },
    );
  }
}
