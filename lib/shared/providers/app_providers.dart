import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/difficulty_stats.dart';
import '../../data/models/match_rules.dart';
import '../../data/models/saved_match.dart';
import '../../data/repositories/local_storage_repository.dart';
import '../../engine/engine.dart';
import '../services/sound_service.dart';

/// Factory signature for creating Chess AI move sources.
typedef AiMoveSourceFactory = MoveSource Function({
  required ChessColor aiColor,
  required AiDifficulty difficulty,
  int? remainingClockSeconds,
});

/// Injected at app startup via [ProviderScope.overrides].
final storageRepositoryProvider = Provider<LocalStorageRepository>(
  (ref) => throw UnimplementedError(
    'storageRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// Random source for color assignment (overridable in deterministic tests).
final randomProvider = Provider<Random>((ref) => Random());

/// Offline sound service (disposed cleanly with ProviderContainer).
final soundServiceProvider = Provider<SoundService>((ref) {
  final service = AudioPlayerSoundService();
  ref.onDispose(service.dispose);
  return service;
});

/// Factory creating a [MoveSource] for the AI player. Defaults to
/// [IsolateAiRunner] in production; overridable in widget tests.
final aiMoveSourceFactoryProvider = Provider<AiMoveSourceFactory>(
  (ref) => ({
    required aiColor,
    required difficulty,
    remainingClockSeconds,
  }) =>
      IsolateAiRunner(
        aiColor: aiColor,
        difficulty: difficulty,
        remainingClockSeconds: remainingClockSeconds,
      ),
);

/// Reactive user display & gameplay settings backed by [LocalStorageRepository].
final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.watch(storageRepositoryProvider).loadSettings();
  }

  Future<void> update(AppSettings next) async {
    state = next;
    await ref.read(storageRepositoryProvider).saveSettings(next);
  }

  Future<void> setThemePreference(AppThemePreference pref) =>
      update(state.copyWith(themePreference: pref));

  Future<void> toggleShowLegalMoves(bool value) =>
      update(state.copyWith(showLegalMoves: value));

  Future<void> toggleShowCoordinates(bool value) =>
      update(state.copyWith(showCoordinates: value));

  Future<void> toggleAutoFlipLocal2p(bool value) =>
      update(state.copyWith(autoFlipLocal2p: value));

  Future<void> toggleSoundEnabled(bool value) =>
      update(state.copyWith(soundEnabled: value));

  Future<void> toggleHapticEnabled(bool value) =>
      update(state.copyWith(hapticEnabled: value));
}

/// Reactive Chess match rules (Clock, Increment, Undo Limit).
final matchRulesProvider =
    NotifierProvider<MatchRulesNotifier, MatchRules>(MatchRulesNotifier.new);

class MatchRulesNotifier extends Notifier<MatchRules> {
  @override
  MatchRules build() {
    return ref.watch(storageRepositoryProvider).loadMatchRules();
  }

  Future<void> update(MatchRules next) async {
    state = next;
    await ref.read(storageRepositoryProvider).saveMatchRules(next);
  }

  Future<void> toggleTimeLimit(bool enabled) =>
      update(state.copyWith(useTimeLimit: enabled));

  Future<void> setInitialTimeMinutes(int minutes) =>
      update(state.copyWith(initialTimeMinutes: minutes));

  Future<void> setIncrementSeconds(int seconds) =>
      update(state.copyWith(incrementSeconds: seconds));

  Future<void> applyPreset(TimeControlPreset preset) => update(
        state.copyWith(
          useTimeLimit: true,
          initialTimeMinutes: preset.minutes,
          incrementSeconds: preset.incrementSeconds,
        ),
      );

  Future<void> setUndoLimit(UndoLimit limit) =>
      update(state.copyWith(undoLimit: limit));
}

/// Per-difficulty win/loss/draw statistics stored offline.
final statsProvider =
    NotifierProvider<StatsNotifier, Map<AiDifficulty, DifficultyStats>>(
  StatsNotifier.new,
);

class StatsNotifier extends Notifier<Map<AiDifficulty, DifficultyStats>> {
  @override
  Map<AiDifficulty, DifficultyStats> build() {
    return ref.watch(storageRepositoryProvider).loadAllStats();
  }

  Future<void> recordResult({
    required AiDifficulty difficulty,
    required GameStatus status,
    required ChessColor humanColor,
  }) async {
    if (!status.isFinished) return;
    final current = state[difficulty] ?? const DifficultyStats();
    final DifficultyStats updated;
    if (status == GameStatus.draw) {
      updated = current.recordDraw();
    } else if (status.winner == humanColor) {
      updated = current.recordWin();
    } else {
      updated = current.recordLoss();
    }

    final nextMap = {...state, difficulty: updated};
    state = nextMap;
    await ref.read(storageRepositoryProvider).saveAllStats(nextMap);
  }

  Future<void> resetAll() async {
    await ref.read(storageRepositoryProvider).clearStats();
    state = {
      for (final d in AiDifficulty.values) d: const DifficultyStats(),
    };
  }
}

/// Tracks the currently auto-saved unfinished match for Home screen "이어하기".
final savedMatchProvider =
    NotifierProvider<SavedMatchNotifier, SavedMatch?>(SavedMatchNotifier.new);

class SavedMatchNotifier extends Notifier<SavedMatch?> {
  @override
  SavedMatch? build() {
    return ref.watch(storageRepositoryProvider).loadSavedMatch();
  }

  Future<void> save(SavedMatch match) async {
    state = match;
    await ref.read(storageRepositoryProvider).saveMatch(match);
  }

  Future<void> clear() async {
    state = null;
    await ref.read(storageRepositoryProvider).clearSavedMatch();
  }
}
