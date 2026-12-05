import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Pod Runners'**
  String get title;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shop;

  /// No description provided for @coins.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get coins;

  /// No description provided for @levels.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get levels;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'CANCEL'**
  String get cancel;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @reward_applied_message.
  ///
  /// In en, this message translates to:
  /// **'Reward applied! (web fallback)'**
  String get reward_applied_message;

  /// No description provided for @tap_to_next.
  ///
  /// In en, this message translates to:
  /// **'...tap to next'**
  String get tap_to_next;

  /// No description provided for @shield.
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get shield;

  /// No description provided for @shield_free_message.
  ///
  /// In en, this message translates to:
  /// **'You have a free shield available today.'**
  String get shield_free_message;

  /// No description provided for @get_shield.
  ///
  /// In en, this message translates to:
  /// **'Get Shield'**
  String get get_shield;

  /// No description provided for @get_shield_message.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to get a one-time shield for today?'**
  String get get_shield_message;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @watch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get watch;

  /// No description provided for @no_watches_left_title.
  ///
  /// In en, this message translates to:
  /// **'No watches left'**
  String get no_watches_left_title;

  /// No description provided for @no_watches_left_message.
  ///
  /// In en, this message translates to:
  /// **'You have used all ad watches for today. Come back tomorrow.'**
  String get no_watches_left_message;

  /// No description provided for @ad_loading_title.
  ///
  /// In en, this message translates to:
  /// **'Ad loading'**
  String get ad_loading_title;

  /// No description provided for @ad_loading_message.
  ///
  /// In en, this message translates to:
  /// **'Ad is loading, please try again in a moment.'**
  String get ad_loading_message;

  /// No description provided for @ad_unavailable_title.
  ///
  /// In en, this message translates to:
  /// **'Ad unavailable'**
  String get ad_unavailable_title;

  /// No description provided for @ad_unavailable_message.
  ///
  /// In en, this message translates to:
  /// **'Ad not available, please try again later.'**
  String get ad_unavailable_message;

  /// No description provided for @earned_coins.
  ///
  /// In en, this message translates to:
  /// **'You earned {coins} coins!'**
  String earned_coins(Object coins);

  /// No description provided for @gold_multiplier_title.
  ///
  /// In en, this message translates to:
  /// **'Gold Multiplier'**
  String get gold_multiplier_title;

  /// No description provided for @gold_multiplier_desc.
  ///
  /// In en, this message translates to:
  /// **'Each upgrade increases your gold multiplier by 0.1. Rewards are multiplied!'**
  String get gold_multiplier_desc;

  /// No description provided for @gold_multiplier_current.
  ///
  /// In en, this message translates to:
  /// **'Current multiplier: {value}'**
  String gold_multiplier_current(Object value);

  /// No description provided for @ad_watched_summary.
  ///
  /// In en, this message translates to:
  /// **'Ad {watched}/{max} watched today'**
  String ad_watched_summary(Object watched, Object max);

  /// No description provided for @created_by_prefix.
  ///
  /// In en, this message translates to:
  /// **'2026 Created by '**
  String get created_by_prefix;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Ver: {version}'**
  String version(Object version);

  /// No description provided for @exit_title.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit_title;

  /// No description provided for @exit_message.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to\nexit the game?'**
  String get exit_message;

  /// No description provided for @exit_button.
  ///
  /// In en, this message translates to:
  /// **'EXIT'**
  String get exit_button;

  /// No description provided for @reset_records_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Reset Records'**
  String get reset_records_confirm_title;

  /// No description provided for @reset_records_confirm_message.
  ///
  /// In en, this message translates to:
  /// **'All your scores and data will be deleted. Are you sure?'**
  String get reset_records_confirm_message;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'RESET'**
  String get reset;

  /// No description provided for @reset_done_title.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset_done_title;

  /// No description provided for @reset_done_message.
  ///
  /// In en, this message translates to:
  /// **'Records reset!'**
  String get reset_done_message;

  /// No description provided for @sound_effects.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound_effects;

  /// No description provided for @sound_effects_subtitle.
  ///
  /// In en, this message translates to:
  /// **'On/Off Sounds'**
  String get sound_effects_subtitle;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @vibration_subtitle.
  ///
  /// In en, this message translates to:
  /// **'On/Off vibration'**
  String get vibration_subtitle;

  /// No description provided for @select_game.
  ///
  /// In en, this message translates to:
  /// **'Select Game'**
  String get select_game;

  /// No description provided for @unlocks_at.
  ///
  /// In en, this message translates to:
  /// **'Unlocks at {km} km'**
  String unlocks_at(Object km);

  /// No description provided for @level_label.
  ///
  /// In en, this message translates to:
  /// **'Level {n}'**
  String level_label(Object n);

  /// No description provided for @shield_granted_snack.
  ///
  /// In en, this message translates to:
  /// **'Shield granted for today'**
  String get shield_granted_snack;

  /// No description provided for @coin_shop_title.
  ///
  /// In en, this message translates to:
  /// **'Coin Shop'**
  String get coin_shop_title;

  /// No description provided for @purchases_safe.
  ///
  /// In en, this message translates to:
  /// **'All purchases are safe and instantly delivered to your account.'**
  String get purchases_safe;

  /// No description provided for @policy_privacy.
  ///
  /// In en, this message translates to:
  /// **'Policy & Privacy'**
  String get policy_privacy;

  /// No description provided for @hot_deal.
  ///
  /// In en, this message translates to:
  /// **'HOT DEAL'**
  String get hot_deal;

  /// No description provided for @no_ads_week.
  ///
  /// In en, this message translates to:
  /// **'No Ads for 1 Week'**
  String get no_ads_week;

  /// No description provided for @purchase_title.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchase_title;

  /// No description provided for @purchase_content_template.
  ///
  /// In en, this message translates to:
  /// **'In-app purchase functionality will be implemented here.\n\nProduct: {product}\nPrice: {price} ₺'**
  String purchase_content_template(Object product, Object price);

  /// No description provided for @purchase_successful.
  ///
  /// In en, this message translates to:
  /// **'Purchase Successful'**
  String get purchase_successful;

  /// No description provided for @received_coins.
  ///
  /// In en, this message translates to:
  /// **'You received {coins} coins.'**
  String received_coins(Object coins);

  /// No description provided for @no_ads_until.
  ///
  /// In en, this message translates to:
  /// **'No ads for 1 week. Enjoy an ad-free experience until {until}!'**
  String no_ads_until(Object until);

  /// No description provided for @purchase_simulation_title.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchase_simulation_title;

  /// No description provided for @purchase_simulation_message.
  ///
  /// In en, this message translates to:
  /// **'Purchase simulation - Feature coming soon!'**
  String get purchase_simulation_message;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @hints_title.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get hints_title;

  /// No description provided for @fuel_tutorial_description.
  ///
  /// In en, this message translates to:
  /// **'Collect fuel tanks to keep going! When the fuel bar on the left empties, the space travel is over.'**
  String get fuel_tutorial_description;

  /// No description provided for @search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search... (e.g. Coin, Tap)'**
  String get search_hint;

  /// No description provided for @no_results_found.
  ///
  /// In en, this message translates to:
  /// **'No results found.'**
  String get no_results_found;

  /// No description provided for @section_game_objects.
  ///
  /// In en, this message translates to:
  /// **'Game Objects'**
  String get section_game_objects;

  /// No description provided for @section_player_actions.
  ///
  /// In en, this message translates to:
  /// **'Player Actions'**
  String get section_player_actions;

  /// No description provided for @section_goals_scoring.
  ///
  /// In en, this message translates to:
  /// **'Goals & Scoring'**
  String get section_goals_scoring;

  /// No description provided for @section_tips.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get section_tips;

  /// No description provided for @obj_coin_title.
  ///
  /// In en, this message translates to:
  /// **'Coin'**
  String get obj_coin_title;

  /// No description provided for @obj_coin_desc.
  ///
  /// In en, this message translates to:
  /// **'Collect these to increase your total space coins. Useful for upgrades.'**
  String get obj_coin_desc;

  /// No description provided for @obj_shield_title.
  ///
  /// In en, this message translates to:
  /// **'Shield'**
  String get obj_shield_title;

  /// No description provided for @obj_shield_desc.
  ///
  /// In en, this message translates to:
  /// **'Temporarily protects you from an explosion or hit.'**
  String get obj_shield_desc;

  /// No description provided for @obj_powerup_title.
  ///
  /// In en, this message translates to:
  /// **'Power-up'**
  String get obj_powerup_title;

  /// No description provided for @obj_powerup_desc.
  ///
  /// In en, this message translates to:
  /// **'Gives short-lived advantages like slow-motion or magnet.'**
  String get obj_powerup_desc;

  /// No description provided for @action_tap_title.
  ///
  /// In en, this message translates to:
  /// **'Tap'**
  String get action_tap_title;

  /// No description provided for @action_tap_desc.
  ///
  /// In en, this message translates to:
  /// **'Apply force to the stick. Timing is key to keep balance.'**
  String get action_tap_desc;

  /// No description provided for @action_hold_title.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get action_hold_title;

  /// No description provided for @action_hold_desc.
  ///
  /// In en, this message translates to:
  /// **'Hold to apply continuous torque for small adjustments.'**
  String get action_hold_desc;

  /// No description provided for @action_quicktap_title.
  ///
  /// In en, this message translates to:
  /// **'Quick Tap'**
  String get action_quicktap_title;

  /// No description provided for @action_quicktap_desc.
  ///
  /// In en, this message translates to:
  /// **'Used to counter sudden shifts or to perform micro-corrections.'**
  String get action_quicktap_desc;

  /// No description provided for @goal_distance_title.
  ///
  /// In en, this message translates to:
  /// **'Distance Goal'**
  String get goal_distance_title;

  /// No description provided for @goal_distance_desc.
  ///
  /// In en, this message translates to:
  /// **'Reach the target distance to complete the goal and earn rewards.'**
  String get goal_distance_desc;

  /// No description provided for @goal_highscore_title.
  ///
  /// In en, this message translates to:
  /// **'High Score'**
  String get goal_highscore_title;

  /// No description provided for @goal_highscore_desc.
  ///
  /// In en, this message translates to:
  /// **'Surpass your previous best to increase leaderboard rank.'**
  String get goal_highscore_desc;

  /// No description provided for @tip_stay_calm_title.
  ///
  /// In en, this message translates to:
  /// **'Stay calm'**
  String get tip_stay_calm_title;

  /// No description provided for @tip_stay_calm_desc.
  ///
  /// In en, this message translates to:
  /// **'Small controlled taps are better than large frantic ones.'**
  String get tip_stay_calm_desc;

  /// No description provided for @tip_watch_heat_title.
  ///
  /// In en, this message translates to:
  /// **'Watch heat'**
  String get tip_watch_heat_title;

  /// No description provided for @tip_watch_heat_desc.
  ///
  /// In en, this message translates to:
  /// **'Avoid overheating by spacing taps when heat is high.'**
  String get tip_watch_heat_desc;

  /// No description provided for @tip_use_rewards_title.
  ///
  /// In en, this message translates to:
  /// **'Use rewards'**
  String get tip_use_rewards_title;

  /// No description provided for @tip_use_rewards_desc.
  ///
  /// In en, this message translates to:
  /// **'Watch rewarded ads only when the extra helps you finish a run.'**
  String get tip_use_rewards_desc;

  /// No description provided for @missions_title.
  ///
  /// In en, this message translates to:
  /// **'Missions'**
  String get missions_title;

  /// No description provided for @quest_title_menu.
  ///
  /// In en, this message translates to:
  /// **'Quests'**
  String get quest_title_menu;

  /// No description provided for @level_task_label.
  ///
  /// In en, this message translates to:
  /// **'Level {n}'**
  String level_task_label(Object n);

  /// No description provided for @task.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get task;

  /// No description provided for @claimed.
  ///
  /// In en, this message translates to:
  /// **'Claimed'**
  String get claimed;

  /// No description provided for @upgrade_shop_title.
  ///
  /// In en, this message translates to:
  /// **'Upgrade Shop'**
  String get upgrade_shop_title;

  /// No description provided for @upgrade_title_menu.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgrade_title_menu;

  /// No description provided for @coin_singular.
  ///
  /// In en, this message translates to:
  /// **'Coin'**
  String get coin_singular;

  /// No description provided for @upgrade_cost_label.
  ///
  /// In en, this message translates to:
  /// **'Upgrade: {cost} Coin'**
  String upgrade_cost_label(Object cost);

  /// No description provided for @upgrade_description.
  ///
  /// In en, this message translates to:
  /// **'Upgrade your meter goal to reach new distances and unlock greater rewards! Each upgrade increases your maximum meter and helps you progress further.'**
  String get upgrade_description;

  /// No description provided for @maximum_level_title.
  ///
  /// In en, this message translates to:
  /// **'Maximum Level!'**
  String get maximum_level_title;

  /// No description provided for @maximum_level_message.
  ///
  /// In en, this message translates to:
  /// **'You have unlocked all goals!\nCongratulations! 🎉'**
  String get maximum_level_message;

  /// No description provided for @insufficient_coins_title.
  ///
  /// In en, this message translates to:
  /// **'Insufficient Coins'**
  String get insufficient_coins_title;

  /// No description provided for @insufficient_coins_message.
  ///
  /// In en, this message translates to:
  /// **'You do not have enough coins for this upgrade. Earn more coins by covering more distance!'**
  String get insufficient_coins_message;

  /// No description provided for @goal_complete_title.
  ///
  /// In en, this message translates to:
  /// **'🎉 Goal Completed! 🎉'**
  String get goal_complete_title;

  /// No description provided for @km_label.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get km_label;

  /// No description provided for @next_goal_label.
  ///
  /// In en, this message translates to:
  /// **'NEXT GOAL'**
  String get next_goal_label;

  /// No description provided for @upgrade_goal_button.
  ///
  /// In en, this message translates to:
  /// **'UPGRADE GOAL'**
  String get upgrade_goal_button;

  /// No description provided for @play_again.
  ///
  /// In en, this message translates to:
  /// **'PLAY AGAIN'**
  String get play_again;

  /// No description provided for @ads_rewarding.
  ///
  /// In en, this message translates to:
  /// **'Ads rewarding...'**
  String get ads_rewarding;

  /// No description provided for @watch_and_earn_coin.
  ///
  /// In en, this message translates to:
  /// **'Watch & Earn Coin'**
  String get watch_and_earn_coin;

  /// No description provided for @you_earned_label.
  ///
  /// In en, this message translates to:
  /// **'You Earned:'**
  String get you_earned_label;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get processing;

  /// No description provided for @watch_ads_triple.
  ///
  /// In en, this message translates to:
  /// **'Watch Ads 3x'**
  String get watch_ads_triple;

  /// No description provided for @dangerous_rock.
  ///
  /// In en, this message translates to:
  /// **'Dangerous Rock'**
  String get dangerous_rock;

  /// No description provided for @collectible.
  ///
  /// In en, this message translates to:
  /// **'Collectible'**
  String get collectible;

  /// No description provided for @collectstones.
  ///
  /// In en, this message translates to:
  /// **'Collect Stones'**
  String get collectstones;

  /// No description provided for @level_tutorial_description.
  ///
  /// In en, this message translates to:
  /// **'Avoid dangerous rocks — each hit costs hull health, and the run ends when it runs out. Grab the green plus to repair. You can watch the \"No Danger Rock\" ad before starting to remove them for this run.'**
  String get level_tutorial_description;

  /// No description provided for @got_it.
  ///
  /// In en, this message translates to:
  /// **'GOT IT!'**
  String get got_it;

  /// No description provided for @dangerous_rocks_removed_web.
  ///
  /// In en, this message translates to:
  /// **'Dangerous rocks removed (web fallback)'**
  String get dangerous_rocks_removed_web;

  /// No description provided for @dangerous_rocks_removed.
  ///
  /// In en, this message translates to:
  /// **'Dangerous rocks removed for this run!'**
  String get dangerous_rocks_removed;

  /// No description provided for @remove_dangerous_rocks.
  ///
  /// In en, this message translates to:
  /// **'Remove dangerous rocks'**
  String get remove_dangerous_rocks;

  /// No description provided for @watch_ad_remove_rocks.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to remove dangerous rocks for this run.'**
  String get watch_ad_remove_rocks;

  /// No description provided for @watch_remove_rocks_button.
  ///
  /// In en, this message translates to:
  /// **'Watch & Remove Rocks'**
  String get watch_remove_rocks_button;

  /// No description provided for @taken_label.
  ///
  /// In en, this message translates to:
  /// **'taken'**
  String get taken_label;

  /// No description provided for @quest_complete_message.
  ///
  /// In en, this message translates to:
  /// **'Quest complete! +{coins} coins'**
  String quest_complete_message(Object coins);

  /// No description provided for @chest_label.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get chest_label;

  /// No description provided for @chest_reward.
  ///
  /// In en, this message translates to:
  /// **'Chest Reward'**
  String get chest_reward;

  /// No description provided for @your_meter_label.
  ///
  /// In en, this message translates to:
  /// **'Your Meter'**
  String get your_meter_label;

  /// No description provided for @current_speed.
  ///
  /// In en, this message translates to:
  /// **'Current Fuel: {speed} km/h'**
  String current_speed(Object speed);

  /// No description provided for @next_speed.
  ///
  /// In en, this message translates to:
  /// **'Next Fuel: {speed} km/h'**
  String next_speed(Object speed);

  /// No description provided for @storyInfoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get storyInfoDialogTitle;

  /// No description provided for @storyTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get storyTabTitle;

  /// No description provided for @characterTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get characterTabTitle;

  /// No description provided for @vehicleTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get vehicleTabTitle;

  /// No description provided for @story1Title.
  ///
  /// In en, this message translates to:
  /// **'Aethron Mission Begins'**
  String get story1Title;

  /// No description provided for @story1.
  ///
  /// In en, this message translates to:
  /// **'In 2205, humanity began interstellar travel with the Aethron spaceship.'**
  String get story1;

  /// No description provided for @story2Title.
  ///
  /// In en, this message translates to:
  /// **'Hyperspace Test'**
  String get story2Title;

  /// No description provided for @story2.
  ///
  /// In en, this message translates to:
  /// **'They wanted to test the feature that allows them to enter hyperspace for new discoveries in space.'**
  String get story2;

  /// No description provided for @story3Title.
  ///
  /// In en, this message translates to:
  /// **'The Heroes\' Assignment'**
  String get story3Title;

  /// No description provided for @story3.
  ///
  /// In en, this message translates to:
  /// **'Our main characters were assigned to take the exploration ship to the farthest reaches of space using the first hyperspace power on this mission.'**
  String get story3;

  /// No description provided for @story4Title.
  ///
  /// In en, this message translates to:
  /// **'Launch Problems'**
  String get story4Title;

  /// No description provided for @story4.
  ///
  /// In en, this message translates to:
  /// **'Unexpected problems arose during launch. There was an explosion in the engine as hyperspace was entered.'**
  String get story4;

  /// No description provided for @story5Title.
  ///
  /// In en, this message translates to:
  /// **'Emergency Escape'**
  String get story5Title;

  /// No description provided for @story5.
  ///
  /// In en, this message translates to:
  /// **'While the entire crew and Aethron 2205 were torn apart in space, Colonel Howard and crew commander Lieutenant Clein saved their lives with the emergency escape pod.'**
  String get story5;

  /// No description provided for @story6Title.
  ///
  /// In en, this message translates to:
  /// **'Survival in the Unknown'**
  String get story6Title;

  /// No description provided for @story6.
  ///
  /// In en, this message translates to:
  /// **'Now, where would these two heroes go in the dark depths of space? What challenges would they face in this struggle for survival?'**
  String get story6;

  /// No description provided for @character1Title.
  ///
  /// In en, this message translates to:
  /// **'Colonel Howard T.'**
  String get character1Title;

  /// No description provided for @character1.
  ///
  /// In en, this message translates to:
  /// **'Position: Commander-in-Chief – Aethron 2205\nPlace of Birth: Mars Colony 3, 2162\nEducation: Solar System Military Academy – Strategic Command and Deep Space Operations\nExpertise: Tactical hyperspace transitions, wormhole navigation, crisis management\n\nThroughout his 35+ year career, Colonel Howard T. has undertaken critical missions on both Earth and outer colonies, pioneering the development of hyperspace transition protocols. Known for his stern demeanor and analytical intelligence, Howard gained fame as the commander who successfully led the ship through the Andromeda passage on Aethron 2205’s first mission. Among his crew, he is nicknamed the “Iron Star.”'**
  String get character1;

  /// No description provided for @character2Title.
  ///
  /// In en, this message translates to:
  /// **'Commander Lieutenant Cleini'**
  String get character2Title;

  /// No description provided for @character2.
  ///
  /// In en, this message translates to:
  /// **'Position: Command Unit Leader – Aethron 2205\nPlace of Birth: Europa Research Base, 2178\nEducation: Galactic Command Institute – Data-Driven Decision Systems and Space Psychology\nExpertise: Command interface systems, crew coordination, AI-assisted mission planning\n\nDespite her young age, Cleini is a leader noted for her outstanding performance. She ensures both technical and human coordination within the command unit and increased the ship’s mission efficiency by 28% by restructuring Aethron 2205’s internal system integrations. Thanks to her empathetic leadership and high intuitive intelligence, Cleini keeps crew morale high and is known as the “Silent Star.”'**
  String get character2;

  /// No description provided for @character3Title.
  ///
  /// In en, this message translates to:
  /// **'GregoryAi – AI Module'**
  String get character3Title;

  /// No description provided for @character3.
  ///
  /// In en, this message translates to:
  /// **'GregoryAi – Advanced Quantum Artificial Intelligence Module\nActivation Year: 2195\nModel: GREGORY-AI v7.4\nMain Duties: Crew support, data analysis, crisis management, ethical consulting\nIntegration: Aethron 2205 Main Command System and Escape Pods\n\nGregoryAi is an AI equipped with human-like empathy algorithms and high intuitive analysis capabilities, playing an active role in all operational processes of Aethron 2205. It constantly monitors the crew’s psychological state and instantly offers solutions to unexpected situations during missions. GregoryAi keeps the team’s morale high with its adherence to ethical protocols and witty responses. Additionally, it optimizes the ship’s data flow, generates hypotheses and evaluates results in scientific research. In times of crisis, it provides the command unit with alternative scenarios and risk analyses, accelerating decision-making processes. GregoryAi is known as the “Digital Friend” by the crew and plays an indispensable role in the success of Aethron 2205.'**
  String get character3;

  /// No description provided for @vehicle1Title.
  ///
  /// In en, this message translates to:
  /// **'Escape Pod – EP-9 VIREX Shelter'**
  String get vehicle1Title;

  /// No description provided for @vehicle1.
  ///
  /// In en, this message translates to:
  /// **'Escape Pod – Model EP-9 “VIREX Shelter”\nProduction Year: 2197\nCapacity: 6 people\nMission: Emergency evacuation, short-term life support, automatic signal transmission\nAI Module: VIREX-Lite 3.2\nEnergy System: Micro ion core + backup battery cells\nCommunication: Quantum signal emitter + low-frequency emergency transmitter\n\nThe EP-9 “VIREX Shelter” model is a high-security escape pod integrated into the emergency protocol of the Aethron 2205 ship. The pod is located in the lower section of the ship’s hull and has an automatic separation system. Each pod is equipped with oxygen, water, and energy reserves to meet the survival needs of the crew for 72 hours. The interior is designed with space optimization, and each seat has a separate biometric identification system. The VIREX-Lite AI module handles post-evacuation route planning, signal transmission, and crew health monitoring. The pod’s exterior is coated with a carbon alloy insulated against electromagnetic interference and has a low radar signature. EP-9 is not just an escape vehicle; it is also a micro command unit that increases the crew’s chances of survival. Escape pods are regularly tested and updated on every Aethron 2205 mission.'**
  String get vehicle1;

  /// No description provided for @vehicle2Title.
  ///
  /// In en, this message translates to:
  /// **'Aethron 2205 – Interstellar Breakthrough'**
  String get vehicle2Title;

  /// No description provided for @vehicle2.
  ///
  /// In en, this message translates to:
  /// **'Aethron 2205 – Humanity’s Interstellar Breakthrough\nConstruction Year: 2198\nProduction Site: Titan Orbital Shipyards\nMission: Deep space exploration, diplomatic contact, hyperspace transition operations, emergency response\nCommand Staff: Colonel Howard T. (Commander-in-Chief), Commander Lieutenant Cleini (Command Unit Leader)\n\nAethron 2205 is a ship considered a milestone in humanity’s interstellar journey. With its dual-core wormhole generator, it can bend the fabric of space-time for instant transitions and also has long-range cruising capability with photon propulsion systems. Its hull is reinforced with a carbon-titanium alloy and protected by electromagnetic shields. The ship’s internal systems are integrated with the VIREX-9 quantum command core. This AI supports commanders with probability calculations and strategic suggestions. The 120-person crew serves in modular living spaces and scientific laboratories. Aethron 2205’s first mission is to investigate unknown signals discovered on the Andromeda passage line and initiate possible diplomatic contacts. On this mission, the ship acts not only as an exploration vehicle but also as humanity’s galactic representative.'**
  String get vehicle2;

  /// No description provided for @upgrade_speed_title.
  ///
  /// In en, this message translates to:
  /// **'Fuel Upgrade'**
  String get upgrade_speed_title;

  /// No description provided for @reward.
  ///
  /// In en, this message translates to:
  /// **'Reward'**
  String get reward;

  /// No description provided for @shield_used_title.
  ///
  /// In en, this message translates to:
  /// **'Shield Used'**
  String get shield_used_title;

  /// No description provided for @shield_used_message.
  ///
  /// In en, this message translates to:
  /// **'Your shield has been used! You can watch another ad to get your next shield.'**
  String get shield_used_message;

  /// No description provided for @refuel_offer_title.
  ///
  /// In en, this message translates to:
  /// **'⛽ Low Fuel!'**
  String get refuel_offer_title;

  /// No description provided for @refuel_offer_desc.
  ///
  /// In en, this message translates to:
  /// **'Purchase fuel and continue your journey!'**
  String get refuel_offer_desc;

  /// No description provided for @refuel_buy.
  ///
  /// In en, this message translates to:
  /// **'Refuel 🛢️'**
  String get refuel_buy;

  /// No description provided for @refuel_decline.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get refuel_decline;

  /// No description provided for @refuel_balance.
  ///
  /// In en, this message translates to:
  /// **'Balance: {gold} 💰'**
  String refuel_balance(int gold);

  /// No description provided for @upgrade_speed_desc.
  ///
  /// In en, this message translates to:
  /// **'Increases your pod\'s fuel capacity. Enables longer travel distances and more efficient energy usage.'**
  String get upgrade_speed_desc;

  /// No description provided for @upgrade_speed_desc_long.
  ///
  /// In en, this message translates to:
  /// **'The fuel upgrade allows your pod to store more fuel, making it possible to travel longer distances and perform maneuvers more efficiently.'**
  String get upgrade_speed_desc_long;

  /// No description provided for @chest_shop_section.
  ///
  /// In en, this message translates to:
  /// **'Chests'**
  String get chest_shop_section;

  /// No description provided for @chest_free_title.
  ///
  /// In en, this message translates to:
  /// **'Daily Free Chest'**
  String get chest_free_title;

  /// No description provided for @chest_free_subtitle.
  ///
  /// In en, this message translates to:
  /// **'1 free chest every day!'**
  String get chest_free_subtitle;

  /// No description provided for @chest_free_claimed.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow'**
  String get chest_free_claimed;

  /// No description provided for @chest_free_open.
  ///
  /// In en, this message translates to:
  /// **'Open Free'**
  String get chest_free_open;

  /// No description provided for @chest_ad_title.
  ///
  /// In en, this message translates to:
  /// **'Ad Chest'**
  String get chest_ad_title;

  /// No description provided for @chest_ad_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad to open!'**
  String get chest_ad_subtitle;

  /// No description provided for @chest_ad_claimed.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow'**
  String get chest_ad_claimed;

  /// No description provided for @chest_ad_open.
  ///
  /// In en, this message translates to:
  /// **'Watch Ad'**
  String get chest_ad_open;

  /// No description provided for @chest_coin_title.
  ///
  /// In en, this message translates to:
  /// **'Coin Chest'**
  String get chest_coin_title;

  /// No description provided for @chest_coin_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Open with coins'**
  String get chest_coin_subtitle;

  /// No description provided for @chest_coin_open.
  ///
  /// In en, this message translates to:
  /// **'Open for {cost}'**
  String chest_coin_open(Object cost);

  /// No description provided for @chest_premium_title.
  ///
  /// In en, this message translates to:
  /// **'Premium Chest'**
  String get chest_premium_title;

  /// No description provided for @chest_premium_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Best rewards guaranteed!'**
  String get chest_premium_subtitle;

  /// No description provided for @chest_opened_title.
  ///
  /// In en, this message translates to:
  /// **'Chest Opened!'**
  String get chest_opened_title;

  /// No description provided for @chest_opened_message.
  ///
  /// In en, this message translates to:
  /// **'You received {coins} coins!'**
  String chest_opened_message(Object coins);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
