import 'dart:async';

import 'package:chess/app.dart';
import 'package:chess/data/repositories/local_storage_repository.dart';
import 'package:chess/engine/engine.dart';
import 'package:chess/features/game/controller/game_controller.dart';
import 'package:chess/shared/providers/app_providers.dart';
import 'package:chess/shared/services/sound_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _InstantMockAi implements MoveSource {
  @override
  Future<ChessMove?> nextMove(ChessBoardState board) async {
    final legal = const ChessRuleEngine().generateLegalMoves(board);
    return legal.isEmpty ? null : legal.first;
  }

  @override
  void forceMoveNow() {}

  @override
  void cancel() {}
}

class _SlowMockAi implements MoveSource {
  Completer<ChessMove?>? _completer;
  ChessBoardState? _board;

  @override
  Future<ChessMove?> nextMove(ChessBoardState board) {
    _board = board;
    _completer = Completer<ChessMove?>();
    return _completer!.future;
  }

  @override
  void forceMoveNow() {
    final c = _completer;
    final b = _board;
    if (c != null && !c.isCompleted && b != null) {
      final legal = const ChessRuleEngine().generateLegalMoves(b);
      c.complete(legal.isEmpty ? null : legal.first);
    }
  }

  @override
  void cancel() {
    final c = _completer;
    if (c != null && !c.isCompleted) {
      c.complete(null);
    }
  }
}

void main() {
  Widget buildTestApp({
    required LocalStorageRepository storage,
    Locale locale = const Locale('ko'),
  }) {
    return ProviderScope(
      overrides: [
        storageRepositoryProvider.overrideWithValue(storage),
        soundServiceProvider.overrideWithValue(const SilentSoundService()),
        aiMoveSourceFactoryProvider.overrideWithValue(
          ({required aiColor, required difficulty, remainingClockSeconds}) =>
              _InstantMockAi(),
        ),
      ],
      child: ChessApp(locale: locale),
    );
  }

  testWidgets('Home screen renders Korean & English UI and starts an AI match',
      (tester) async {
    final storage = InMemoryStorageRepository();
    await tester.pumpWidget(buildTestApp(storage: storage, locale: const Locale('ko')));
    await tester.pumpAndSettle();

    expect(find.text('체스'), findsOneWidget);
    expect(find.text('AI 대전'), findsOneWidget);
    expect(find.text('로컬 2인'), findsOneWidget);
    expect(find.text('근거리 2인'), findsOneWidget);

    // Start AI match
    await tester.ensureVisible(find.text('중급 AI와 대국 시작'));
    await tester.tap(find.text('중급 AI와 대국 시작'));
    await tester.pumpAndSettle();

    expect(find.text('AI 대전 · 중급'), findsOneWidget);

    // Play a legal move via GameController and verify SAN appears in HUD
    final element = tester.element(find.text('AI 대전 · 중급'));
    final container = ProviderScope.containerOf(element);
    container
        .read(gameControllerProvider.notifier)
        .onSquareTapped(Square.fromNotation('e2')!);
    container
        .read(gameControllerProvider.notifier)
        .onSquareTapped(Square.fromNotation('e4')!);
    await tester.pumpAndSettle();

    expect(container.read(gameControllerProvider).board.moveCount, 2);
    expect(find.textContaining('1. e4'), findsOneWidget);
  });

  testWidgets('English locale and Dark Slate theme switch cleanly in SettingsSheet',
      (tester) async {
    final storage = InMemoryStorageRepository();
    await tester.pumpWidget(buildTestApp(storage: storage, locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Chess'), findsOneWidget);
    expect(find.text('Classic Chess'), findsOneWidget);

    // Open Settings sheet and switch to Dark Slate theme
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Dark'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(storage.loadSettings().themePreference.name, 'dark');
  });

  testWidgets('Adaptive Move Now button appears at 10s twice, then at 5s',
      (tester) async {
    final storage = InMemoryStorageRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageRepositoryProvider.overrideWithValue(storage),
          soundServiceProvider.overrideWithValue(const SilentSoundService()),
          aiMoveSourceFactoryProvider.overrideWithValue(
            ({required aiColor, required difficulty, remainingClockSeconds}) =>
                _SlowMockAi(),
          ),
        ],
        child: const ChessApp(locale: Locale('ko')),
      ),
    );
    await tester.pumpAndSettle();

    // Start AI match (White = human, Black = AI)
    await tester.ensureVisible(find.text('중급 AI와 대국 시작'));
    await tester.tap(find.text('중급 AI와 대국 시작'));
    await tester.pumpAndSettle();

    final element = tester.element(find.text('AI 대전 · 중급'));
    final container = ProviderScope.containerOf(element);
    final ctrl = container.read(gameControllerProvider.notifier);

    void playHumanMove(String from, String to) {
      ctrl.onSquareTapped(Square.fromNotation(from)!);
      ctrl.onSquareTapped(Square.fromNotation(to)!);
    }

    // ── Turn 1 (longThinkCount == 0 -> threshold 10s) ──
    playHumanMove('e2', 'e4');
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('바로 두기'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('바로 두기'), findsOneWidget);

    await tester.tap(find.text('바로 두기'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(gameControllerProvider).aiLongThinkCount, 1);
    expect(find.text('바로 두기'), findsNothing);

    // ── Turn 2 (longThinkCount == 1 -> threshold still 10s) ──
    playHumanMove('d2', 'd4');
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('바로 두기'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('바로 두기'), findsOneWidget);

    await tester.tap(find.text('바로 두기'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(gameControllerProvider).aiLongThinkCount, 2);

    // ── Turn 3 (longThinkCount >= 2 -> threshold drops to 5s!) ──
    playHumanMove('g1', 'f3');
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('바로 두기'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('바로 두기'), findsOneWidget);

    await tester.tap(find.text('바로 두기'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(gameControllerProvider).aiLongThinkCount, 3);
  });
}
