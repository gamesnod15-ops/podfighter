import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:pod_fighter/engine/game_engine.dart';

/// Main game engine provider
final gameEngineProvider = Provider<GameEngine>((ref) {
  return GameEngine();
});

/// Player state provider
final playerStateProvider = StateNotifierProvider<PlayerStateNotifier, void>((
  ref,
) {
  final engine = ref.watch(gameEngineProvider);
  return PlayerStateNotifier(engine.player);
});

/// Simple notifier for player state
class PlayerStateNotifier extends StateNotifier<void> {
  final dynamic player;

  PlayerStateNotifier(this.player) : super(null);

  void updateHealth(int health) {
    // Update player health
    state = null; // Trigger rebuild
  }
}

/// Game session provider
final gameSessionProvider =
    StateNotifierProvider<GameSessionNotifier, GameSessionState>((ref) {
      return GameSessionNotifier();
    });

class GameSessionNotifier extends StateNotifier<GameSessionState> {
  GameSessionNotifier()
    : super(const GameSessionState(isRunning: false, score: 0, reach: 0.0));

  void startGame() {
    state = state.copyWith(isRunning: true);
  }

  void endGame() {
    state = state.copyWith(isRunning: false);
  }

  void updateScore(int score) {
    state = state.copyWith(score: score);
  }

  void updateReach(double reach) {
    state = state.copyWith(reach: reach);
  }
}

class GameSessionState {
  final bool isRunning;
  final int score;
  final double reach;

  const GameSessionState({
    required this.isRunning,
    required this.score,
    required this.reach,
  });

  GameSessionState copyWith({bool? isRunning, int? score, double? reach}) {
    return GameSessionState(
      isRunning: isRunning ?? this.isRunning,
      score: score ?? this.score,
      reach: reach ?? this.reach,
    );
  }
}
