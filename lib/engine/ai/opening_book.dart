import 'dart:math';

import '../model/chess_board_state.dart';
import '../model/chess_move.dart';
import '../rules/chess_rule_engine.dart';

/// Curated classical Chess opening book keyed by space-separated UCI history.
///
/// Covers major mainlines (Italian, Ruy Lopez, Scotch, Sicilian, French,
/// Caro-Kann, Queen's Gambit, London, King's Indian, English, Reti) so the AI
/// plays natural, varied, high-quality openings instantaneously.
class OpeningBook {
  const OpeningBook._();

  static const Map<String, List<String>> _lines = {
    // Move 1 (White)
    '': ['e2e4', 'd2d4', 'g1f3', 'c2c4'],

    // Replies to 1. e4
    'e2e4': ['e7e5', 'c7c5', 'e7e6', 'c7c6', 'd7d5'],
    'e2e4 e7e5': ['g1f3', 'f1c4', 'b1c3'],
    'e2e4 e7e5 g1f3': ['b8c6', 'g8f6'],
    'e2e4 e7e5 g1f3 b8c6': ['f1b5', 'f1c4', 'd2d4'],
    // Ruy Lopez
    'e2e4 e7e5 g1f3 b8c6 f1b5': ['a7a6', 'g8f6', 'f8c5'],
    'e2e4 e7e5 g1f3 b8c6 f1b5 a7a6': ['b5a4', 'b5c6'],
    'e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4': ['g8f6', 'b7b5'],
    'e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6': ['e1g1', 'd2d3'],
    'e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1': ['f8e7', 'b7b5'],
    // Italian Game
    'e2e4 e7e5 g1f3 b8c6 f1c4': ['f8c5', 'g8f6'],
    'e2e4 e7e5 g1f3 b8c6 f1c4 f8c5': ['c2c3', 'd2d3', 'e1g1'],
    'e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3': ['g8f6', 'd7d6'],
    'e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6': ['d2d4', 'd2d3'],
    'e2e4 e7e5 g1f3 b8c6 f1c4 g8f6': ['d2d3', 'f3g5', 'b1c3'],
    // Scotch Game
    'e2e4 e7e5 g1f3 b8c6 d2d4': ['e5d4'],
    'e2e4 e7e5 g1f3 b8c6 d2d4 e5d4': ['f3d4'],
    'e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4': ['g8f6', 'f8c5'],
    // Petrov
    'e2e4 e7e5 g1f3 g8f6': ['f3e5', 'b1c3', 'd2d4'],
    'e2e4 e7e5 g1f3 g8f6 f3e5': ['d7d6'],
    'e2e4 e7e5 g1f3 g8f6 f3e5 d7d6': ['e5f3'],
    'e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3': ['f6e4'],

    // Sicilian Defense
    'e2e4 c7c5': ['g1f3', 'b1c3', 'c2c3'],
    'e2e4 c7c5 g1f3': ['d7d6', 'b8c6', 'e7e6'],
    'e2e4 c7c5 g1f3 d7d6': ['d2d4', 'f1b5'],
    'e2e4 c7c5 g1f3 d7d6 d2d4': ['c5d4'],
    'e2e4 c7c5 g1f3 d7d6 d2d4 c5d4': ['f3d4'],
    'e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4': ['g8f6'],
    'e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6': ['b1c3'],
    'e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3': ['a7a6', 'g7g6', 'b8c6'],
    'e2e4 c7c5 g1f3 b8c6': ['d2d4', 'f1b5'],
    'e2e4 c7c5 g1f3 b8c6 d2d4': ['c5d4'],
    'e2e4 c7c5 g1f3 b8c6 d2d4 c5d4': ['f3d4'],
    'e2e4 c7c5 g1f3 e7e6': ['d2d4', 'b1c3'],
    'e2e4 c7c5 g1f3 e7e6 d2d4': ['c5d4'],
    'e2e4 c7c5 g1f3 e7e6 d2d4 c5d4': ['f3d4'],

    // French Defense
    'e2e4 e7e6': ['d2d4', 'g1f3'],
    'e2e4 e7e6 d2d4': ['d7d5'],
    'e2e4 e7e6 d2d4 d7d5': ['b1c3', 'b1d2', 'e4e5', 'e4d5'],
    'e2e4 e7e6 d2d4 d7d5 e4e5': ['c7c5'],
    'e2e4 e7e6 d2d4 d7d5 e4e5 c7c5': ['c2c3'],
    'e2e4 e7e6 d2d4 d7d5 b1c3': ['g8f6', 'f8b4'],

    // Caro-Kann Defense
    'e2e4 c7c6': ['d2d4', 'b1c3'],
    'e2e4 c7c6 d2d4': ['d7d5'],
    'e2e4 c7c6 d2d4 d7d5': ['b1c3', 'e4e5', 'e4d5'],
    'e2e4 c7c6 d2d4 d7d5 e4e5': ['c8f5'],
    'e2e4 c7c6 d2d4 d7d5 b1c3': ['d5e4'],
    'e2e4 c7c6 d2d4 d7d5 b1c3 d5e4': ['c3e4'],
    'e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4': ['c8f5', 'b8d7'],

    // Scandinavian
    'e2e4 d7d5': ['e4d5'],
    'e2e4 d7d5 e4d5': ['d8d5', 'g8f6'],
    'e2e4 d7d5 e4d5 d8d5': ['b1c3'],
    'e2e4 d7d5 e4d5 d8d5 b1c3': ['d5a5', 'd5d8'],

    // Replies to 1. d4
    'd2d4': ['d7d5', 'g8f6', 'e7e6'],
    'd2d4 d7d5': ['c2c4', 'g1f3', 'c1f4'],
    // Queen's Gambit
    'd2d4 d7d5 c2c4': ['e7e6', 'c7c6', 'd5c4'],
    'd2d4 d7d5 c2c4 e7e6': ['b1c3', 'g1f3'],
    'd2d4 d7d5 c2c4 e7e6 b1c3': ['g8f6', 'f8e7'],
    'd2d4 d7d5 c2c4 e7e6 b1c3 g8f6': ['c1g5', 'g1f3', 'c4d5'],
    'd2d4 d7d5 c2c4 c7c6': ['g1f3', 'b1c3'],
    'd2d4 d7d5 c2c4 c7c6 g1f3': ['g8f6'],
    'd2d4 d7d5 c2c4 c7c6 g1f3 g8f6': ['b1c3', 'e2e3'],
    'd2d4 d7d5 c2c4 d5c4': ['g1f3', 'e2e3'],
    // London System
    'd2d4 d7d5 c1f4': ['g8f6', 'c7c5', 'e7e6'],
    'd2d4 d7d5 c1f4 g8f6': ['e2e3', 'g1f3'],
    // Indian Defenses
    'd2d4 g8f6': ['c2c4', 'g1f3', 'c1f4'],
    'd2d4 g8f6 c2c4': ['e7e6', 'g7g6'],
    'd2d4 g8f6 c2c4 e7e6': ['b1c3', 'g1f3'],
    'd2d4 g8f6 c2c4 e7e6 b1c3': ['f8b4', 'd7d5'],
    'd2d4 g8f6 c2c4 g7g6': ['b1c3', 'g1f3'],
    'd2d4 g8f6 c2c4 g7g6 b1c3': ['f8g7', 'd7d5'],
    'd2d4 g8f6 c2c4 g7g6 b1c3 f8g7': ['e2e4', 'g1f3'],
    'd2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4': ['d7d6'],
    'd2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6': ['g1f3', 'f2f3'],

    // English & Reti
    'c2c4': ['e7e5', 'g8f6', 'c7c5', 'e7e6'],
    'c2c4 e7e5': ['b1c3', 'g2g3'],
    'c2c4 e7e5 b1c3': ['g8f6', 'b8c6'],
    'g1f3': ['d7d5', 'g8f6', 'c7c5'],
    'g1f3 d7d5': ['d2d4', 'g2g3', 'c2c4'],
    'g1f3 g8f6': ['c2c4', 'd2d4', 'g2g3'],
  };

  /// Picks a legal book move if the current position matches the standard
  /// opening tree from the initial starting position.
  ///
  /// When [openingKeyOverride] is supplied (e.g. from a FEN-only Isolate worker),
  /// looks up directly without needing `board.history` to be populated.
  static ChessMove? lookup(
    ChessBoardState board, {
    ChessRuleEngine ruleEngine = const ChessRuleEngine(),
    Random? random,
    String? openingKeyOverride,
  }) {
    final String key;
    if (openingKeyOverride != null) {
      key = openingKeyOverride;
    } else {
      if (board.history.length > 10) return null;
      final ucis = [for (final m in board.history) m.uci];
      key = ucis.join(' ');
    }

    final candidates = _lines[key];
    if (candidates == null || candidates.isEmpty) return null;

    // Guard against custom FEN setups (e.g. puzzles/tests) with empty history.
    if (openingKeyOverride == null) {
      final ucis = [for (final m in board.history) m.uci];
      final standardAtHistory = ucis.isEmpty
          ? ChessBoardState.initial()
          : ruleEngine.replayUciMoves(ucis);
      if (standardAtHistory.zobristKey != board.zobristKey) {
        return null;
      }
    }

    final rng = random ?? Random();
    final shuffled = List<String>.from(candidates)..shuffle(rng);
    for (final uci in shuffled) {
      final move = ruleEngine.findMoveByUci(board, uci);
      if (move != null) return move;
    }
    return null;
  }
}
