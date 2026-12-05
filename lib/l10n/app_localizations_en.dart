// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get title => 'Pod Runners';

  @override
  String get play => 'Play';

  @override
  String get settings => 'Settings';

  @override
  String get shop => 'Shop';

  @override
  String get coins => 'Coins';

  @override
  String get levels => 'Levels';

  @override
  String get ok => 'OK';

  @override
  String get cancel => 'CANCEL';

  @override
  String get score => 'Score';

  @override
  String get level => 'Level';

  @override
  String get loading => 'Loading...';

  @override
  String get reward_applied_message => 'Reward applied! (web fallback)';

  @override
  String get tap_to_next => '...tap to next';

  @override
  String get shield => 'Shield';

  @override
  String get shield_free_message => 'You have a free shield available today.';

  @override
  String get get_shield => 'Get Shield';

  @override
  String get get_shield_message =>
      'Watch a short ad to get a one-time shield for today?';

  @override
  String get no => 'No';

  @override
  String get watch => 'Watch';

  @override
  String get no_watches_left_title => 'No watches left';

  @override
  String get no_watches_left_message =>
      'You have used all ad watches for today. Come back tomorrow.';

  @override
  String get ad_loading_title => 'Ad loading';

  @override
  String get ad_loading_message =>
      'Ad is loading, please try again in a moment.';

  @override
  String get ad_unavailable_title => 'Ad unavailable';

  @override
  String get ad_unavailable_message =>
      'Ad not available, please try again later.';

  @override
  String earned_coins(Object coins) {
    return 'You earned $coins coins!';
  }

  @override
  String get gold_multiplier_title => 'Gold Multiplier';

  @override
  String get gold_multiplier_desc =>
      'Each upgrade increases your gold multiplier by 0.1. Rewards are multiplied!';

  @override
  String gold_multiplier_current(Object value) {
    return 'Current multiplier: $value';
  }

  @override
  String ad_watched_summary(Object watched, Object max) {
    return 'Ad $watched/$max watched today';
  }

  @override
  String get created_by_prefix => '2026 Created by ';

  @override
  String version(Object version) {
    return 'Ver: $version';
  }

  @override
  String get exit_title => 'Exit';

  @override
  String get exit_message => 'Are you sure you want to\nexit the game?';

  @override
  String get exit_button => 'EXIT';

  @override
  String get reset_records_confirm_title => 'Reset Records';

  @override
  String get reset_records_confirm_message =>
      'All your scores and data will be deleted. Are you sure?';

  @override
  String get reset => 'RESET';

  @override
  String get reset_done_title => 'Reset';

  @override
  String get reset_done_message => 'Records reset!';

  @override
  String get sound_effects => 'Sound';

  @override
  String get sound_effects_subtitle => 'On/Off Sounds';

  @override
  String get vibration => 'Vibration';

  @override
  String get vibration_subtitle => 'On/Off vibration';

  @override
  String get select_game => 'Select Game';

  @override
  String unlocks_at(Object km) {
    return 'Unlocks at $km km';
  }

  @override
  String level_label(Object n) {
    return 'Level $n';
  }

  @override
  String get shield_granted_snack => 'Shield granted for today';

  @override
  String get coin_shop_title => 'Coin Shop';

  @override
  String get purchases_safe =>
      'All purchases are safe and instantly delivered to your account.';

  @override
  String get policy_privacy => 'Policy & Privacy';

  @override
  String get hot_deal => 'HOT DEAL';

  @override
  String get no_ads_week => 'No Ads for 1 Week';

  @override
  String get purchase_title => 'Purchase';

  @override
  String purchase_content_template(Object product, Object price) {
    return 'In-app purchase functionality will be implemented here.\n\nProduct: $product\nPrice: $price ₺';
  }

  @override
  String get purchase_successful => 'Purchase Successful';

  @override
  String received_coins(Object coins) {
    return 'You received $coins coins.';
  }

  @override
  String no_ads_until(Object until) {
    return 'No ads for 1 week. Enjoy an ad-free experience until $until!';
  }

  @override
  String get purchase_simulation_title => 'Purchase';

  @override
  String get purchase_simulation_message =>
      'Purchase simulation - Feature coming soon!';

  @override
  String get confirm => 'Confirm';

  @override
  String get hints_title => 'Hints';

  @override
  String get fuel_tutorial_description =>
      'Collect fuel tanks to keep going! When the fuel bar on the left empties, the space travel is over.';

  @override
  String get search_hint => 'Search... (e.g. Coin, Tap)';

  @override
  String get no_results_found => 'No results found.';

  @override
  String get section_game_objects => 'Game Objects';

  @override
  String get section_player_actions => 'Player Actions';

  @override
  String get section_goals_scoring => 'Goals & Scoring';

  @override
  String get section_tips => 'Tips';

  @override
  String get obj_coin_title => 'Coin';

  @override
  String get obj_coin_desc =>
      'Collect these to increase your total space coins. Useful for upgrades.';

  @override
  String get obj_shield_title => 'Shield';

  @override
  String get obj_shield_desc =>
      'Temporarily protects you from an explosion or hit.';

  @override
  String get obj_powerup_title => 'Power-up';

  @override
  String get obj_powerup_desc =>
      'Gives short-lived advantages like slow-motion or magnet.';

  @override
  String get action_tap_title => 'Tap';

  @override
  String get action_tap_desc =>
      'Apply force to the stick. Timing is key to keep balance.';

  @override
  String get action_hold_title => 'Hold';

  @override
  String get action_hold_desc =>
      'Hold to apply continuous torque for small adjustments.';

  @override
  String get action_quicktap_title => 'Quick Tap';

  @override
  String get action_quicktap_desc =>
      'Used to counter sudden shifts or to perform micro-corrections.';

  @override
  String get goal_distance_title => 'Distance Goal';

  @override
  String get goal_distance_desc =>
      'Reach the target distance to complete the goal and earn rewards.';

  @override
  String get goal_highscore_title => 'High Score';

  @override
  String get goal_highscore_desc =>
      'Surpass your previous best to increase leaderboard rank.';

  @override
  String get tip_stay_calm_title => 'Stay calm';

  @override
  String get tip_stay_calm_desc =>
      'Small controlled taps are better than large frantic ones.';

  @override
  String get tip_watch_heat_title => 'Watch heat';

  @override
  String get tip_watch_heat_desc =>
      'Avoid overheating by spacing taps when heat is high.';

  @override
  String get tip_use_rewards_title => 'Use rewards';

  @override
  String get tip_use_rewards_desc =>
      'Watch rewarded ads only when the extra helps you finish a run.';

  @override
  String get missions_title => 'Missions';

  @override
  String get quest_title_menu => 'Quests';

  @override
  String level_task_label(Object n) {
    return 'Level $n';
  }

  @override
  String get task => 'Task';

  @override
  String get claimed => 'Claimed';

  @override
  String get upgrade_shop_title => 'Upgrade Shop';

  @override
  String get upgrade_title_menu => 'Upgrade';

  @override
  String get coin_singular => 'Coin';

  @override
  String upgrade_cost_label(Object cost) {
    return 'Upgrade: $cost Coin';
  }

  @override
  String get upgrade_description =>
      'Upgrade your meter goal to reach new distances and unlock greater rewards! Each upgrade increases your maximum meter and helps you progress further.';

  @override
  String get maximum_level_title => 'Maximum Level!';

  @override
  String get maximum_level_message =>
      'You have unlocked all goals!\nCongratulations! 🎉';

  @override
  String get insufficient_coins_title => 'Insufficient Coins';

  @override
  String get insufficient_coins_message =>
      'You do not have enough coins for this upgrade. Earn more coins by covering more distance!';

  @override
  String get goal_complete_title => '🎉 Goal Completed! 🎉';

  @override
  String get km_label => 'km';

  @override
  String get next_goal_label => 'NEXT GOAL';

  @override
  String get upgrade_goal_button => 'UPGRADE GOAL';

  @override
  String get play_again => 'PLAY AGAIN';

  @override
  String get ads_rewarding => 'Ads rewarding...';

  @override
  String get watch_and_earn_coin => 'Watch & Earn Coin';

  @override
  String get you_earned_label => 'You Earned:';

  @override
  String get processing => 'Processing';

  @override
  String get watch_ads_triple => 'Watch Ads 3x';

  @override
  String get dangerous_rock => 'Dangerous Rock';

  @override
  String get collectible => 'Collectible';

  @override
  String get collectstones => 'Collect Stones';

  @override
  String get level_tutorial_description =>
      'Avoid dangerous rocks — each hit costs hull health, and the run ends when it runs out. Grab the green plus to repair. You can watch the \"No Danger Rock\" ad before starting to remove them for this run.';

  @override
  String get got_it => 'GOT IT!';

  @override
  String get dangerous_rocks_removed_web =>
      'Dangerous rocks removed (web fallback)';

  @override
  String get dangerous_rocks_removed => 'Dangerous rocks removed for this run!';

  @override
  String get remove_dangerous_rocks => 'Remove dangerous rocks';

  @override
  String get watch_ad_remove_rocks =>
      'Watch an ad to remove dangerous rocks for this run.';

  @override
  String get watch_remove_rocks_button => 'Watch & Remove Rocks';

  @override
  String get taken_label => 'taken';

  @override
  String quest_complete_message(Object coins) {
    return 'Quest complete! +$coins coins';
  }

  @override
  String get chest_label => 'Chest';

  @override
  String get chest_reward => 'Chest Reward';

  @override
  String get your_meter_label => 'Your Meter';

  @override
  String current_speed(Object speed) {
    return 'Current Fuel: $speed km/h';
  }

  @override
  String next_speed(Object speed) {
    return 'Next Fuel: $speed km/h';
  }

  @override
  String get storyInfoDialogTitle => 'Info';

  @override
  String get storyTabTitle => 'Story';

  @override
  String get characterTabTitle => 'Characters';

  @override
  String get vehicleTabTitle => 'Vehicles';

  @override
  String get story1Title => 'Aethron Mission Begins';

  @override
  String get story1 =>
      'In 2205, humanity began interstellar travel with the Aethron spaceship.';

  @override
  String get story2Title => 'Hyperspace Test';

  @override
  String get story2 =>
      'They wanted to test the feature that allows them to enter hyperspace for new discoveries in space.';

  @override
  String get story3Title => 'The Heroes\' Assignment';

  @override
  String get story3 =>
      'Our main characters were assigned to take the exploration ship to the farthest reaches of space using the first hyperspace power on this mission.';

  @override
  String get story4Title => 'Launch Problems';

  @override
  String get story4 =>
      'Unexpected problems arose during launch. There was an explosion in the engine as hyperspace was entered.';

  @override
  String get story5Title => 'Emergency Escape';

  @override
  String get story5 =>
      'While the entire crew and Aethron 2205 were torn apart in space, Colonel Howard and crew commander Lieutenant Clein saved their lives with the emergency escape pod.';

  @override
  String get story6Title => 'Survival in the Unknown';

  @override
  String get story6 =>
      'Now, where would these two heroes go in the dark depths of space? What challenges would they face in this struggle for survival?';

  @override
  String get character1Title => 'Colonel Howard T.';

  @override
  String get character1 =>
      'Position: Commander-in-Chief – Aethron 2205\nPlace of Birth: Mars Colony 3, 2162\nEducation: Solar System Military Academy – Strategic Command and Deep Space Operations\nExpertise: Tactical hyperspace transitions, wormhole navigation, crisis management\n\nThroughout his 35+ year career, Colonel Howard T. has undertaken critical missions on both Earth and outer colonies, pioneering the development of hyperspace transition protocols. Known for his stern demeanor and analytical intelligence, Howard gained fame as the commander who successfully led the ship through the Andromeda passage on Aethron 2205’s first mission. Among his crew, he is nicknamed the “Iron Star.”';

  @override
  String get character2Title => 'Commander Lieutenant Cleini';

  @override
  String get character2 =>
      'Position: Command Unit Leader – Aethron 2205\nPlace of Birth: Europa Research Base, 2178\nEducation: Galactic Command Institute – Data-Driven Decision Systems and Space Psychology\nExpertise: Command interface systems, crew coordination, AI-assisted mission planning\n\nDespite her young age, Cleini is a leader noted for her outstanding performance. She ensures both technical and human coordination within the command unit and increased the ship’s mission efficiency by 28% by restructuring Aethron 2205’s internal system integrations. Thanks to her empathetic leadership and high intuitive intelligence, Cleini keeps crew morale high and is known as the “Silent Star.”';

  @override
  String get character3Title => 'GregoryAi – AI Module';

  @override
  String get character3 =>
      'GregoryAi – Advanced Quantum Artificial Intelligence Module\nActivation Year: 2195\nModel: GREGORY-AI v7.4\nMain Duties: Crew support, data analysis, crisis management, ethical consulting\nIntegration: Aethron 2205 Main Command System and Escape Pods\n\nGregoryAi is an AI equipped with human-like empathy algorithms and high intuitive analysis capabilities, playing an active role in all operational processes of Aethron 2205. It constantly monitors the crew’s psychological state and instantly offers solutions to unexpected situations during missions. GregoryAi keeps the team’s morale high with its adherence to ethical protocols and witty responses. Additionally, it optimizes the ship’s data flow, generates hypotheses and evaluates results in scientific research. In times of crisis, it provides the command unit with alternative scenarios and risk analyses, accelerating decision-making processes. GregoryAi is known as the “Digital Friend” by the crew and plays an indispensable role in the success of Aethron 2205.';

  @override
  String get vehicle1Title => 'Escape Pod – EP-9 VIREX Shelter';

  @override
  String get vehicle1 =>
      'Escape Pod – Model EP-9 “VIREX Shelter”\nProduction Year: 2197\nCapacity: 6 people\nMission: Emergency evacuation, short-term life support, automatic signal transmission\nAI Module: VIREX-Lite 3.2\nEnergy System: Micro ion core + backup battery cells\nCommunication: Quantum signal emitter + low-frequency emergency transmitter\n\nThe EP-9 “VIREX Shelter” model is a high-security escape pod integrated into the emergency protocol of the Aethron 2205 ship. The pod is located in the lower section of the ship’s hull and has an automatic separation system. Each pod is equipped with oxygen, water, and energy reserves to meet the survival needs of the crew for 72 hours. The interior is designed with space optimization, and each seat has a separate biometric identification system. The VIREX-Lite AI module handles post-evacuation route planning, signal transmission, and crew health monitoring. The pod’s exterior is coated with a carbon alloy insulated against electromagnetic interference and has a low radar signature. EP-9 is not just an escape vehicle; it is also a micro command unit that increases the crew’s chances of survival. Escape pods are regularly tested and updated on every Aethron 2205 mission.';

  @override
  String get vehicle2Title => 'Aethron 2205 – Interstellar Breakthrough';

  @override
  String get vehicle2 =>
      'Aethron 2205 – Humanity’s Interstellar Breakthrough\nConstruction Year: 2198\nProduction Site: Titan Orbital Shipyards\nMission: Deep space exploration, diplomatic contact, hyperspace transition operations, emergency response\nCommand Staff: Colonel Howard T. (Commander-in-Chief), Commander Lieutenant Cleini (Command Unit Leader)\n\nAethron 2205 is a ship considered a milestone in humanity’s interstellar journey. With its dual-core wormhole generator, it can bend the fabric of space-time for instant transitions and also has long-range cruising capability with photon propulsion systems. Its hull is reinforced with a carbon-titanium alloy and protected by electromagnetic shields. The ship’s internal systems are integrated with the VIREX-9 quantum command core. This AI supports commanders with probability calculations and strategic suggestions. The 120-person crew serves in modular living spaces and scientific laboratories. Aethron 2205’s first mission is to investigate unknown signals discovered on the Andromeda passage line and initiate possible diplomatic contacts. On this mission, the ship acts not only as an exploration vehicle but also as humanity’s galactic representative.';

  @override
  String get upgrade_speed_title => 'Fuel Upgrade';

  @override
  String get reward => 'Reward';

  @override
  String get shield_used_title => 'Shield Used';

  @override
  String get shield_used_message =>
      'Your shield has been used! You can watch another ad to get your next shield.';

  @override
  String get refuel_offer_title => '⛽ Low Fuel!';

  @override
  String get refuel_offer_desc => 'Purchase fuel and continue your journey!';

  @override
  String get refuel_buy => 'Refuel 🛢️';

  @override
  String get refuel_decline => 'No, thanks';

  @override
  String refuel_balance(int gold) {
    return 'Balance: $gold 💰';
  }

  @override
  String get upgrade_speed_desc =>
      'Increases your pod\'s fuel capacity. Enables longer travel distances and more efficient energy usage.';

  @override
  String get upgrade_speed_desc_long =>
      'The fuel upgrade allows your pod to store more fuel, making it possible to travel longer distances and perform maneuvers more efficiently.';

  @override
  String get chest_shop_section => 'Chests';

  @override
  String get chest_free_title => 'Daily Free Chest';

  @override
  String get chest_free_subtitle => '1 free chest every day!';

  @override
  String get chest_free_claimed => 'Come back tomorrow';

  @override
  String get chest_free_open => 'Open Free';

  @override
  String get chest_ad_title => 'Ad Chest';

  @override
  String get chest_ad_subtitle => 'Watch an ad to open!';

  @override
  String get chest_ad_claimed => 'Come back tomorrow';

  @override
  String get chest_ad_open => 'Watch Ad';

  @override
  String get chest_coin_title => 'Coin Chest';

  @override
  String get chest_coin_subtitle => 'Open with coins';

  @override
  String chest_coin_open(Object cost) {
    return 'Open for $cost';
  }

  @override
  String get chest_premium_title => 'Premium Chest';

  @override
  String get chest_premium_subtitle => 'Best rewards guaranteed!';

  @override
  String get chest_opened_title => 'Chest Opened!';

  @override
  String chest_opened_message(Object coins) {
    return 'You received $coins coins!';
  }
}
