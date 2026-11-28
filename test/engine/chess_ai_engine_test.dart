import 'package:chess/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ruleEngine = ChessRuleEngine();

  group('DartChessAiEngine & OpeningBook', () {
    test('opening book supplies valid responses from starting position and after 1. e4', () {
      final initial = ChessBoardState.initial();
      final m1 = OpeningBook.lookup(initial);
      expect(m1, isNotNull);
      expect(ruleEngine.generateLegalMoves(initial), contains(m1));

      final afterE4 = ruleEngine.replayUciMoves(['e2e4']);
      final m2 = OpeningBook.lookup(afterE4);
      expect(m2, isNotNull);
      expect(ruleEngine.generateLegalMoves(afterE4), contains(m2));
    });

    test('AI finds immediate checkmate-in-1 across all difficulty tiers', () {
      // White to move: Qa8# or Qf7# — here clean back-rank mate: Re8#
      final board = ChessBoardState.fromFen(
        '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1',
      );
      final ai = DartChessAiEngine();

      for (final diff in AiDifficulty.values) {
        final move = ai.findBestMoveSync(
          board: board,
          aiColor: ChessColor.white,
          difficulty: diff,
          maxThinkMsOverride: 500,
        );
        expect(move, isNotNull);
        expect(move!.uci, 'e1e8', reason: 'Expected Re8# at $diff');
      }
    });

    test('AI captures an undefended hanging Queen', () {
      // White rook on e1 can take undefended Black queen on e5
      final board = ChessBoardState.fromFen(
        '4k3/ppp2ppp/8/4q3/8/8/PPP2PPP/4R1K1 w - - 0 1',
      );
      final ai = DartChessAiEngine();
      final move = ai.findBestMoveSync(
        board: board,
        aiColor: ChessColor.white,
        difficulty: AiDifficulty.intermediate,
        maxThinkMsOverride: 600,
      );
      expect(move?.uci, 'e1e5');
    });

    test('IsolateAiRunner returns a legal move asynchronously in a worker isolate', () async {
      final board = ruleEngine.replayUciMoves(['e2e4', 'e7e5']);
      final runner = IsolateAiRunner(
        aiColor: ChessColor.white,
        difficulty: AiDifficulty.intermediate,
        enforceMinDelay: false,
      );

      final move = await runner.nextMove(board);
      expect(move, isNotNull);
      expect(ruleEngine.generateLegalMoves(board), contains(move));
      runner.cancel();
    });

    test('Beginner AI responds quickly in complex tactical middlegame', () async {
      // Cluttered tactical middlegame with many captures and checks available
      final complex = ChessBoardState.fromFen(
        'r1bq1rk1/pp2bppp/2n1pn2/2pp4/3P4/2PBPN2/PP1N1PPP/R1BQ1RK1 w - - 0 8',
      );
      final runner = IsolateAiRunner(
        aiColor: ChessColor.white,
        difficulty: AiDifficulty.beginner,
        enforceMinDelay: false,
      );

      final sw = Stopwatch()..start();
      final move = await runner.nextMove(complex);
      sw.stop();

      expect(move, isNotNull);
      expect(ruleEngine.generateLegalMoves(complex), contains(move));
      expect(sw.elapsedMilliseconds, lessThan(1500));
    });

    test('IsolateAiRunner.forceMoveNow immediately returns a legal move', () async {
      final complex = ChessBoardState.fromFen(
        'r1bq1rk1/pp2bppp/2n1pn2/2pp4/3P4/2PBPN2/PP1N1PPP/R1BQ1RK1 w - - 0 8',
      );
      final runner = IsolateAiRunner(
        aiColor: ChessColor.white,
        difficulty: AiDifficulty.expert,
        enforceMinDelay: false,
      );

      final futureMove = runner.nextMove(complex);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      runner.forceMoveNow();

      final move = await futureMove;
      expect(move, isNotNull);
      expect(ruleEngine.generateLegalMoves(complex), contains(move));
    });
  });
}
