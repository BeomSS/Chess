import 'dart:math';
import 'dart:typed_data';

import '../model/chess_board_state.dart';
import '../model/chess_color.dart';
import '../model/chess_move.dart';
import '../model/piece.dart';
import '../model/square.dart';
import '../rules/chess_rule_engine.dart';
import 'ai_difficulty.dart';
import 'ai_engine.dart';
import 'chess_evaluator.dart';
import 'opening_book.dart';
import 'zobrist_hash.dart';

/// Pure Dart Chess AI engine featuring:
/// - Compact `Int8List(64)` make/unmake board with incremental Zobrist hashing
/// - Iterative Deepening + Negamax Alpha-Beta (PVS)
/// - Quiescence Search (captures & promotions)
/// - Transposition Table (64K entries)
/// - MVV-LVA, Killer Moves, and History Heuristic move ordering
/// - Check Extensions, Null-Move Pruning, and Late Move Reductions (LMR)
/// - Classical Opening Book & Difficulty calibration
class DartChessAiEngine implements ChessAiEngine {
  DartChessAiEngine({
    this.ruleEngine = const ChessRuleEngine(),
    Random? random,
  }) : _random = random ?? Random();

  final ChessRuleEngine ruleEngine;
  final Random _random;

  static const int _inf = 50000;
  static const int _mateScore = 30000;
  static const int _mateThreshold = 29000;
  static const int _maxPly = 96;

  // Transposition Table (65,536 entries)
  static const int _ttSize = 1 << 16;
  static const int _ttMask = _ttSize - 1;
  static const int _ttExact = 1;
  static const int _ttLower = 2;
  static const int _ttUpper = 3;

  final Int64List _ttKeys = Int64List(_ttSize);
  final Int32List _ttScores = Int32List(_ttSize);
  final Int32List _ttMoves = Int32List(_ttSize);
  final Int8List _ttDepths = Int8List(_ttSize);
  final Int8List _ttFlags = Int8List(_ttSize);

  // Move flags in packed 32-bit move integer
  static const int _flagCapture = 1 << 15;
  static const int _flagEnPassant = 1 << 16;
  static const int _flagCastleK = 1 << 17;
  static const int _flagCastleQ = 1 << 18;

  // Fast internal board state
  final Int8List _board = Int8List(64);
  int _side = 1; // 1 = White, -1 = Black
  int _castling = 0;
  int _ep = -1;
  int _halfMove = 0;
  int _hash = 0;
  int _whiteKingSq = 60;
  int _blackKingSq = 4;

  // Undo stacks
  final Int8List _undoCaptured = Int8List(_maxPly);
  final Int8List _undoCastling = Int8List(_maxPly);
  final Int8List _undoEp = Int8List(_maxPly);
  final Int16List _undoHalfMove = Int16List(_maxPly);
  final Int64List _undoHash = Int64List(_maxPly);

  // Position history hashes for repetition detection (game history + search path)
  final List<int> _hashHistory = [];

  // Move ordering heuristics
  final Int32List _killers1 = Int32List(_maxPly);
  final Int32List _killers2 = Int32List(_maxPly);
  final Int32List _historyTable = Int32List(2 * 64 * 64);

  // Search control
  final Stopwatch _stopwatch = Stopwatch();
  int _budgetMs = 1000;
  int _maxQuiescenceDepth = 6;
  int _nodes = 0;
  bool _timeUp = false;
  bool _allowNullMove = true;

  static const int _maxCheckExtensions = 2;

  static const List<int> _knightDr = [-2, -2, -1, -1, 1, 1, 2, 2];
  static const List<int> _knightDc = [-1, 1, -2, 2, -2, 2, -1, 1];
  static const List<int> _kingDr = [-1, -1, -1, 0, 0, 1, 1, 1];
  static const List<int> _kingDc = [-1, 0, 1, -1, 1, -1, 0, 1];
  static const List<int> _bishopDr = [-1, -1, 1, 1];
  static const List<int> _bishopDc = [-1, 1, -1, 1];
  static const List<int> _rookDr = [-1, 1, 0, 0];
  static const List<int> _rookDc = [0, 0, -1, 1];

  static const List<int> _mvvValues = [0, 100, 320, 330, 500, 900, 20000];

  static int _packMove(
    int from,
    int to, {
    int promo = 0,
    int flags = 0,
  }) =>
      from | (to << 6) | (promo << 12) | flags;

  static int _moveFrom(int m) => m & 63;
  static int _moveTo(int m) => (m >> 6) & 63;
  static int _movePromo(int m) => (m >> 12) & 7;
  static bool _isCaptureMove(int m) => (m & _flagCapture) != 0;

  @override
  ChessMove? findBestMoveSync({
    required ChessBoardState board,
    required ChessColor aiColor,
    required AiDifficulty difficulty,
    int? maxThinkMsOverride,
    String? openingKeyOverride,
    void Function(String uci)? onBestMoveFound,
  }) {
    final legalMoves = ruleEngine.generateLegalMoves(board);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) return legalMoves.first;

    // 1. Opening book lookup (Intermediate and above)
    if (difficulty.useOpeningBook) {
      final bookMove = OpeningBook.lookup(
        board,
        ruleEngine: ruleEngine,
        random: _random,
        openingKeyOverride: openingKeyOverride,
      );
      if (bookMove != null) return bookMove;
    }

    // 2. Load state into fast make/unmake board
    _loadBoard(board);
    _clearHeuristics();
    _allowNullMove = difficulty == AiDifficulty.advanced ||
        difficulty == AiDifficulty.expert;
    _maxQuiescenceDepth = switch (difficulty) {
      AiDifficulty.beginner => 2,
      AiDifficulty.intermediate => 4,
      AiDifficulty.advanced => 6,
      AiDifficulty.expert => 7,
    };
    _budgetMs = maxThinkMsOverride ?? difficulty.maxThinkMs;
    _nodes = 0;
    _timeUp = false;
    _stopwatch
      ..reset()
      ..start();

    final rootMoves = _generatePseudoMoves(capturesOnly: false);
    final validRootMoves = <int>[];
    for (final m in rootMoves) {
      if (_makeMove(m, 0)) {
        validRootMoves.add(m);
        _unmakeMove(m, 0);
      }
    }
    if (validRootMoves.isEmpty) return legalMoves.first;

    var bestPacked = validRootMoves.first;
    var rootScores = <int, int>{};

    // Margin used at root for Beginner/Intermediate slight move variety so
    // fail-low moves are never mistaken for near-optimal candidates.
    final int varietyMargin = switch (difficulty) {
      AiDifficulty.beginner => 160,
      AiDifficulty.intermediate => 22,
      AiDifficulty.advanced || AiDifficulty.expert => 0,
    };

    // 3. Iterative deepening up to difficulty.maxDepth
    for (var depth = 1; depth <= difficulty.maxDepth; depth++) {
      final iterScores = <int, int>{};
      var alpha = -_inf;
      const beta = _inf;
      var iterBest = bestPacked;
      var iterBestScore = -_inf;

      // Order root moves with previous best move first
      _orderMoves(validRootMoves, 0, bestPacked);

      for (var i = 0; i < validRootMoves.length; i++) {
        if (_timeUp && iterScores.isNotEmpty) break;
        if (i > 0 && _stopwatch.elapsedMilliseconds >= _budgetMs) {
          _timeUp = true;
          break;
        }

        final move = validRootMoves[i];
        _makeMove(move, 0);

        int score;
        if (varietyMargin > 0 && depth == difficulty.maxDepth) {
          // Search with a widened lower bound so moves truly within
          // `varietyMargin` of the best move receive exact scores, while
          // worse moves fail low strictly below `alpha - varietyMargin`.
          final floorAlpha =
              alpha > -_mateThreshold ? alpha - varietyMargin - 10 : -_inf;
          score = -_negamax(
            depth - 1,
            -beta,
            -floorAlpha,
            1,
            allowNull: true,
            extensionsUsed: 0,
          );
        } else if (i == 0) {
          score = -_negamax(
            depth - 1,
            -beta,
            -alpha,
            1,
            allowNull: true,
            extensionsUsed: 0,
          );
        } else {
          // Principal Variation Search (zero window)
          score = -_negamax(
            depth - 1,
            -alpha - 1,
            -alpha,
            1,
            allowNull: true,
            extensionsUsed: 0,
          );
          if (score > alpha && score < beta && !_timeUp) {
            score = -_negamax(
              depth - 1,
              -beta,
              -alpha,
              1,
              allowNull: true,
              extensionsUsed: 0,
            );
          }
        }

        _unmakeMove(move, 0);

        if (_timeUp && (depth > 1 || iterScores.isNotEmpty)) break;

        iterScores[move] = score;
        if (score > iterBestScore) {
          iterBestScore = score;
          iterBest = move;
        }
        if (score > alpha) {
          alpha = score;
        }
      }

      if (iterScores.isNotEmpty && (!_timeUp || depth == 1)) {
        bestPacked = iterBest;
        rootScores = iterScores;
        onBestMoveFound?.call(_packedToUci(bestPacked));
        // Stop early on forced checkmate found
        if (iterBestScore.abs() >= _mateThreshold) {
          break;
        }
      }

      if (_timeUp || _stopwatch.elapsedMilliseconds >= (_budgetMs * 0.72)) {
        break;
      }
    }

    // 4. Difficulty calibration for Beginner / Intermediate slight variety
    int chosenPacked = bestPacked;
    if (difficulty == AiDifficulty.beginner && rootScores.length > 1) {
      chosenPacked = _pickBeginnerMove(rootScores, bestPacked);
    } else if (difficulty == AiDifficulty.intermediate &&
        rootScores.length > 1) {
      chosenPacked = _pickSlightlyVariedMove(rootScores, bestPacked, margin: 22);
    }

    final uci = _packedToUci(chosenPacked);
    return ruleEngine.findMoveByUci(board, uci) ?? legalMoves.first;
  }

  int _pickBeginnerMove(Map<int, int> scores, int bestMove) {
    final bestScore = scores[bestMove] ?? 0;
    // Never miss an immediate checkmate-in-1
    if (bestScore >= _mateThreshold) return bestMove;

    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    // Pick among top moves within 180cp of best so Beginner plays sensibly yet beatable
    final pool = sorted
        .where((e) => bestScore - e.value <= 180)
        .take(5)
        .toList(growable: false);
    if (pool.length <= 1) return bestMove;
    // Slight preference toward top moves
    final idx = _random.nextInt(pool.length);
    return pool[idx].key;
  }

  int _pickSlightlyVariedMove(
    Map<int, int> scores,
    int bestMove, {
    required int margin,
  }) {
    final bestScore = scores[bestMove] ?? 0;
    if (bestScore >= _mateThreshold) return bestMove;
    final close = scores.entries
        .where((e) => bestScore - e.value <= margin)
        .map((e) => e.key)
        .toList(growable: false);
    if (close.length <= 1) return bestMove;
    return close[_random.nextInt(close.length)];
  }

  int _negamax(
    int depth,
    int alpha,
    int beta,
    int ply, {
    required bool allowNull,
    required int extensionsUsed,
  }) {
    if (_timeUp) return 0;
    if ((++_nodes & 255) == 0) {
      if (_stopwatch.elapsedMilliseconds >= _budgetMs) {
        _timeUp = true;
        return 0;
      }
    }

    if (ply >= _maxPly - 1) {
      return ChessEvaluator.evaluate(_board, _side);
    }

    // Draw checks: 50-move rule or repetition
    if (_halfMove >= 100 || _isRepetition()) {
      return 0;
    }

    final inCheck = _isSideInCheck(_side);
    // Bounded check extension (avoid horizon blindness without depth blowup)
    final shouldExtend = inCheck && extensionsUsed < _maxCheckExtensions;
    final effectiveDepth = shouldExtend ? depth + 1 : depth;
    final nextExt = shouldExtend ? extensionsUsed + 1 : extensionsUsed;

    if (effectiveDepth <= 0) {
      return _quiescence(alpha, beta, ply, 0);
    }

    final origAlpha = alpha;
    final ttIdx = _hash & _ttMask;
    var ttMove = 0;

    if (_ttKeys[ttIdx] == _hash) {
      ttMove = _ttMoves[ttIdx];
      if (_ttDepths[ttIdx] >= effectiveDepth) {
        var ttScore = _ttScores[ttIdx];
        if (ttScore > _mateThreshold) {
          ttScore -= ply;
        } else if (ttScore < -_mateThreshold) {
          ttScore += ply;
        }
        final flag = _ttFlags[ttIdx];
        if (flag == _ttExact) return ttScore;
        if (flag == _ttLower && ttScore > alpha) alpha = ttScore;
        if (flag == _ttUpper && ttScore < beta) beta = ttScore;
        if (alpha >= beta) return ttScore;
      }
    }

    // Null-Move Pruning (safe when not in check & side has non-pawn material)
    if (_allowNullMove &&
        allowNull &&
        !inCheck &&
        effectiveDepth >= 3 &&
        _hasNonPawnMaterial(_side)) {
      final savedEp = _ep;
      final savedHash = _hash;
      if (_ep != -1) {
        _hash ^= ZobristHash.enPassantFileKeys[_ep & 7];
        _ep = -1;
      }
      _side = -_side;
      _hash ^= ZobristHash.sideToMoveKey;

      final reduction = effectiveDepth >= 6 ? 3 : 2;
      final nullScore = -_negamax(
        effectiveDepth - 1 - reduction,
        -beta,
        -beta + 1,
        ply + 1,
        allowNull: false,
        extensionsUsed: nextExt,
      );

      _side = -_side;
      _ep = savedEp;
      _hash = savedHash;

      if (_timeUp) return 0;
      if (nullScore >= beta && nullScore < _mateThreshold) {
        return beta;
      }
    }

    final moves = _generatePseudoMoves(capturesOnly: false);
    _orderMoves(moves, ply, ttMove);

    var legalCount = 0;
    var bestScore = -_inf;
    var bestMove = 0;

    for (var i = 0; i < moves.length; i++) {
      final move = moves[i];
      if (!_makeMove(move, ply)) continue;
      legalCount++;

      int score;
      final isQuiet = !_isCaptureMove(move) && _movePromo(move) == 0;

      if (legalCount == 1) {
        score = -_negamax(
          effectiveDepth - 1,
          -beta,
          -alpha,
          ply + 1,
          allowNull: true,
          extensionsUsed: nextExt,
        );
      } else {
        // Late Move Reductions (LMR) for quiet late moves
        var reduction = 0;
        if (effectiveDepth >= 3 &&
            legalCount >= 4 &&
            isQuiet &&
            !inCheck &&
            !_isSideInCheck(_side)) {
          reduction = legalCount >= 10 && effectiveDepth >= 5 ? 2 : 1;
        }

        score = -_negamax(
          effectiveDepth - 1 - reduction,
          -alpha - 1,
          -alpha,
          ply + 1,
          allowNull: true,
          extensionsUsed: nextExt,
        );

        if (score > alpha && reduction > 0 && !_timeUp) {
          score = -_negamax(
            effectiveDepth - 1,
            -alpha - 1,
            -alpha,
            ply + 1,
            allowNull: true,
            extensionsUsed: nextExt,
          );
        }

        if (score > alpha && score < beta && !_timeUp) {
          score = -_negamax(
            effectiveDepth - 1,
            -beta,
            -alpha,
            ply + 1,
            allowNull: true,
            extensionsUsed: nextExt,
          );
        }
      }

      _unmakeMove(move, ply);

      if (_timeUp) return 0;

      if (score > bestScore) {
        bestScore = score;
        bestMove = move;
        if (score > alpha) {
          alpha = score;
          if (alpha >= beta) {
            if (isQuiet) {
              if (_killers1[ply] != move) {
                _killers2[ply] = _killers1[ply];
                _killers1[ply] = move;
              }
              final sideIdx = _side == 1 ? 0 : 1;
              final hIdx = (sideIdx << 12) | (_moveFrom(move) << 6) | _moveTo(move);
              final bonus = effectiveDepth * effectiveDepth;
              _historyTable[hIdx] = (_historyTable[hIdx] + bonus).clamp(0, 100000);
            }
            break;
          }
        }
      }
    }

    if (legalCount == 0) {
      if (inCheck) {
        return -_mateScore + ply;
      }
      return 0; // Stalemate
    }

    // Store in Transposition Table
    var storeScore = bestScore;
    if (storeScore > _mateThreshold) {
      storeScore += ply;
    } else if (storeScore < -_mateThreshold) {
      storeScore -= ply;
    }

    final int flag;
    if (bestScore <= origAlpha) {
      flag = _ttUpper;
    } else if (bestScore >= beta) {
      flag = _ttLower;
    } else {
      flag = _ttExact;
    }

    _ttKeys[ttIdx] = _hash;
    _ttScores[ttIdx] = storeScore;
    _ttMoves[ttIdx] = bestMove;
    _ttDepths[ttIdx] = effectiveDepth;
    _ttFlags[ttIdx] = flag;

    return bestScore;
  }

  int _quiescence(int alpha, int beta, int ply, int qDepth) {
    if (_timeUp) return 0;
    if ((++_nodes & 255) == 0) {
      if (_stopwatch.elapsedMilliseconds >= _budgetMs) {
        _timeUp = true;
        return 0;
      }
    }

    final standPat = ChessEvaluator.evaluate(_board, _side);
    if (ply >= _maxPly - 1 || qDepth >= _maxQuiescenceDepth) {
      return standPat;
    }

    if (standPat >= beta) return beta;
    if (standPat > alpha) alpha = standPat;

    // Delta pruning: if even capturing a Queen can't raise alpha, return
    if (standPat + 1050 < alpha) return alpha;

    final captures = _generatePseudoMoves(capturesOnly: true);
    _orderMoves(captures, ply, 0);

    for (var i = 0; i < captures.length; i++) {
      final move = captures[i];
      if (!_makeMove(move, ply)) continue;
      final score = -_quiescence(-beta, -alpha, ply + 1, qDepth + 1);
      _unmakeMove(move, ply);

      if (_timeUp) return 0;
      if (score >= beta) return beta;
      if (score > alpha) alpha = score;
    }

    return alpha;
  }

  void _orderMoves(List<int> moves, int ply, int ttMove) {
    if (moves.length <= 1) return;
    final k1 = ply < _maxPly ? _killers1[ply] : 0;
    final k2 = ply < _maxPly ? _killers2[ply] : 0;
    final sideOffset = _side == 1 ? 0 : 4096;

    final scores = Int32List(moves.length);
    for (var i = 0; i < moves.length; i++) {
      final m = moves[i];
      if (m == ttMove && ttMove != 0) {
        scores[i] = 2000000;
        continue;
      }
      var s = 0;
      final promo = _movePromo(m);
      if (promo != 0) {
        s += 900000 + promo * 1000;
      }
      if (_isCaptureMove(m)) {
        final victim = (m & _flagEnPassant) != 0 ? 1 : _board[_moveTo(m)].abs();
        final attacker = _board[_moveFrom(m)].abs();
        s += 500000 + _mvvValues[victim] * 10 - _mvvValues[attacker];
      } else if (m == k1) {
        s += 300000;
      } else if (m == k2) {
        s += 250000;
      } else {
        s += _historyTable[sideOffset | (_moveFrom(m) << 6) | _moveTo(m)];
      }
      scores[i] = s;
    }

    // Insertion sort (very fast for typical chess branching factor ~30)
    for (var i = 1; i < moves.length; i++) {
      final m = moves[i];
      final sc = scores[i];
      var j = i - 1;
      while (j >= 0 && scores[j] < sc) {
        moves[j + 1] = moves[j];
        scores[j + 1] = scores[j];
        j--;
      }
      moves[j + 1] = m;
      scores[j + 1] = sc;
    }
  }

  bool _makeMove(int move, int ply) {
    final from = _moveFrom(move);
    final to = _moveTo(move);
    final promo = _movePromo(move);
    final piece = _board[from];
    final captured = _board[to];

    _undoCaptured[ply] = captured;
    _undoCastling[ply] = _castling;
    _undoEp[ply] = _ep;
    _undoHalfMove[ply] = _halfMove;
    _undoHash[ply] = _hash;

    var h = _hash;

    // Remove old EP & castling from hash
    if (_ep != -1) {
      h ^= ZobristHash.enPassantFileKeys[_ep & 7];
    }
    h ^= ZobristHash.castlingKeys[_castling];

    // Remove moving piece from `from`
    h ^= ZobristHash.pieceKeyForSignedCode(piece, from);
    _board[from] = 0;

    // Remove captured piece
    if ((move & _flagEnPassant) != 0) {
      final capSq = (from & 56) | (to & 7);
      final capPawn = _board[capSq];
      h ^= ZobristHash.pieceKeyForSignedCode(capPawn, capSq);
      _board[capSq] = 0;
    } else if (captured != 0) {
      h ^= ZobristHash.pieceKeyForSignedCode(captured, to);
    }

    // Place moved or promoted piece on `to`
    final placed = promo != 0 ? (piece > 0 ? promo : -promo) : piece;
    _board[to] = placed;
    h ^= ZobristHash.pieceKeyForSignedCode(placed, to);

    // Handle castling rook movement
    if ((move & _flagCastleK) != 0) {
      final rowBase = piece > 0 ? 56 : 0;
      final rook = _board[rowBase + 7];
      h ^= ZobristHash.pieceKeyForSignedCode(rook, rowBase + 7);
      h ^= ZobristHash.pieceKeyForSignedCode(rook, rowBase + 5);
      _board[rowBase + 5] = rook;
      _board[rowBase + 7] = 0;
    } else if ((move & _flagCastleQ) != 0) {
      final rowBase = piece > 0 ? 56 : 0;
      final rook = _board[rowBase];
      h ^= ZobristHash.pieceKeyForSignedCode(rook, rowBase);
      h ^= ZobristHash.pieceKeyForSignedCode(rook, rowBase + 3);
      _board[rowBase + 3] = rook;
      _board[rowBase] = 0;
    }

    // Update king position tracker
    if (piece == 6) {
      _whiteKingSq = to;
      _castling &= ~3;
    } else if (piece == -6) {
      _blackKingSq = to;
      _castling &= ~12;
    }

    // Revoke castling rights on rook square activity
    if (from == 63 || to == 63) _castling &= ~1;
    if (from == 56 || to == 56) _castling &= ~2;
    if (from == 7 || to == 7) _castling &= ~4;
    if (from == 0 || to == 0) _castling &= ~8;

    // En passant target
    if ((piece == 1 || piece == -1) && ((from - to).abs() == 16)) {
      _ep = (from + to) >> 1;
      h ^= ZobristHash.enPassantFileKeys[_ep & 7];
    } else {
      _ep = -1;
    }

    // Half-move clock
    if (piece.abs() == 1 || captured != 0 || (move & _flagEnPassant) != 0) {
      _halfMove = 0;
    } else {
      _halfMove++;
    }

    h ^= ZobristHash.castlingKeys[_castling];
    h ^= ZobristHash.sideToMoveKey;

    final moverSide = _side;
    _side = -_side;
    _hash = h;
    _hashHistory.add(_hash);

    // Verify king of moverSide is not left in check
    if (_isSideInCheck(moverSide)) {
      _unmakeMove(move, ply);
      return false;
    }

    return true;
  }

  void _unmakeMove(int move, int ply) {
    _hashHistory.removeLast();

    final from = _moveFrom(move);
    final to = _moveTo(move);
    final promo = _movePromo(move);
    _side = -_side;

    final placed = _board[to];
    final originalPiece = promo != 0 ? _side : placed; // pawn if promoted

    _board[from] = originalPiece;
    _board[to] = _undoCaptured[ply];

    if ((move & _flagEnPassant) != 0) {
      final capSq = (from & 56) | (to & 7);
      _board[capSq] = -_side; // opponent pawn
      _board[to] = 0;
    } else if ((move & _flagCastleK) != 0) {
      final rowBase = _side == 1 ? 56 : 0;
      _board[rowBase + 7] = _board[rowBase + 5];
      _board[rowBase + 5] = 0;
    } else if ((move & _flagCastleQ) != 0) {
      final rowBase = _side == 1 ? 56 : 0;
      _board[rowBase] = _board[rowBase + 3];
      _board[rowBase + 3] = 0;
    }

    if (originalPiece == 6) {
      _whiteKingSq = from;
    } else if (originalPiece == -6) {
      _blackKingSq = from;
    }

    _castling = _undoCastling[ply];
    _ep = _undoEp[ply];
    _halfMove = _undoHalfMove[ply];
    _hash = _undoHash[ply];
  }

  List<int> _generatePseudoMoves({required bool capturesOnly}) {
    final moves = <int>[];
    final side = _side;

    for (var sq = 0; sq < 64; sq++) {
      final p = _board[sq];
      if (p == 0 || (side == 1 ? p < 0 : p > 0)) continue;
      final type = p > 0 ? p : -p;
      final r = sq >> 3;
      final c = sq & 7;

      switch (type) {
        case 1: // Pawn
          final dir = side == 1 ? -1 : 1;
          final startRow = side == 1 ? 6 : 1;
          final promoRow = side == 1 ? 0 : 7;
          final nr = r + dir;
          if (nr >= 0 && nr < 8) {
            final oneSq = (nr << 3) | c;
            if (_board[oneSq] == 0) {
              if (nr == promoRow) {
                moves.add(_packMove(sq, oneSq, promo: 5));
                if (!capturesOnly) {
                  moves.add(_packMove(sq, oneSq, promo: 4));
                  moves.add(_packMove(sq, oneSq, promo: 3));
                  moves.add(_packMove(sq, oneSq, promo: 2));
                }
              } else if (!capturesOnly) {
                moves.add(_packMove(sq, oneSq));
                if (r == startRow) {
                  final twoSq = ((r + dir * 2) << 3) | c;
                  if (_board[twoSq] == 0) {
                    moves.add(_packMove(sq, twoSq));
                  }
                }
              }
            }
            // Diagonal captures
            for (final dc in const [-1, 1]) {
              final nc = c + dc;
              if (nc < 0 || nc >= 8) continue;
              final capSq = (nr << 3) | nc;
              final target = _board[capSq];
              if (target != 0 && (side == 1 ? target < 0 : target > 0)) {
                if (nr == promoRow) {
                  moves.add(_packMove(sq, capSq, promo: 5, flags: _flagCapture));
                  moves.add(_packMove(sq, capSq, promo: 2, flags: _flagCapture));
                  if (!capturesOnly) {
                    moves.add(_packMove(sq, capSq, promo: 4, flags: _flagCapture));
                    moves.add(_packMove(sq, capSq, promo: 3, flags: _flagCapture));
                  }
                } else {
                  moves.add(_packMove(sq, capSq, flags: _flagCapture));
                }
              } else if (capSq == _ep) {
                moves.add(
                  _packMove(sq, capSq, flags: _flagCapture | _flagEnPassant),
                );
              }
            }
          }

        case 2: // Knight
          for (var k = 0; k < 8; k++) {
            final nr = r + _knightDr[k];
            final nc = c + _knightDc[k];
            if (nr < 0 || nr >= 8 || nc < 0 || nc >= 8) continue;
            final to = (nr << 3) | nc;
            final target = _board[to];
            if (target == 0) {
              if (!capturesOnly) moves.add(_packMove(sq, to));
            } else if (side == 1 ? target < 0 : target > 0) {
              moves.add(_packMove(sq, to, flags: _flagCapture));
            }
          }

        case 3: // Bishop
          _genSliders(sq, r, c, _bishopDr, _bishopDc, capturesOnly, moves);

        case 4: // Rook
          _genSliders(sq, r, c, _rookDr, _rookDc, capturesOnly, moves);

        case 5: // Queen
          _genSliders(sq, r, c, _bishopDr, _bishopDc, capturesOnly, moves);
          _genSliders(sq, r, c, _rookDr, _rookDc, capturesOnly, moves);

        case 6: // King
          for (var k = 0; k < 8; k++) {
            final nr = r + _kingDr[k];
            final nc = c + _kingDc[k];
            if (nr < 0 || nr >= 8 || nc < 0 || nc >= 8) continue;
            final to = (nr << 3) | nc;
            final target = _board[to];
            if (target == 0) {
              if (!capturesOnly) moves.add(_packMove(sq, to));
            } else if (side == 1 ? target < 0 : target > 0) {
              moves.add(_packMove(sq, to, flags: _flagCapture));
            }
          }
          if (!capturesOnly) {
            _genCastles(sq, side, moves);
          }
      }
    }
    return moves;
  }

  void _genSliders(
    int sq,
    int r,
    int c,
    List<int> drs,
    List<int> dcs,
    bool capturesOnly,
    List<int> out,
  ) {
    final side = _side;
    for (var d = 0; d < 4; d++) {
      final dr = drs[d];
      final dc = dcs[d];
      var nr = r + dr;
      var nc = c + dc;
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final to = (nr << 3) | nc;
        final target = _board[to];
        if (target == 0) {
          if (!capturesOnly) out.add(_packMove(sq, to));
        } else {
          if (side == 1 ? target < 0 : target > 0) {
            out.add(_packMove(sq, to, flags: _flagCapture));
          }
          break;
        }
        nr += dr;
        nc += dc;
      }
    }
  }

  void _genCastles(int kingSq, int side, List<int> out) {
    final enemy = -side;
    if (side == 1 && kingSq == 60) {
      if ((_castling & 1) != 0 &&
          _board[61] == 0 &&
          _board[62] == 0 &&
          _board[63] == 4 &&
          !_isSquareAttackedBy(60, enemy) &&
          !_isSquareAttackedBy(61, enemy) &&
          !_isSquareAttackedBy(62, enemy)) {
        out.add(_packMove(60, 62, flags: _flagCastleK));
      }
      if ((_castling & 2) != 0 &&
          _board[59] == 0 &&
          _board[58] == 0 &&
          _board[57] == 0 &&
          _board[56] == 4 &&
          !_isSquareAttackedBy(60, enemy) &&
          !_isSquareAttackedBy(59, enemy) &&
          !_isSquareAttackedBy(58, enemy)) {
        out.add(_packMove(60, 58, flags: _flagCastleQ));
      }
    } else if (side == -1 && kingSq == 4) {
      if ((_castling & 4) != 0 &&
          _board[5] == 0 &&
          _board[6] == 0 &&
          _board[7] == -4 &&
          !_isSquareAttackedBy(4, enemy) &&
          !_isSquareAttackedBy(5, enemy) &&
          !_isSquareAttackedBy(6, enemy)) {
        out.add(_packMove(4, 6, flags: _flagCastleK));
      }
      if ((_castling & 8) != 0 &&
          _board[3] == 0 &&
          _board[2] == 0 &&
          _board[1] == 0 &&
          _board[0] == -4 &&
          !_isSquareAttackedBy(4, enemy) &&
          !_isSquareAttackedBy(3, enemy) &&
          !_isSquareAttackedBy(2, enemy)) {
        out.add(_packMove(4, 2, flags: _flagCastleQ));
      }
    }
  }

  bool _isSideInCheck(int side) {
    final kingSq = side == 1 ? _whiteKingSq : _blackKingSq;
    return _isSquareAttackedBy(kingSq, -side);
  }

  bool _isSquareAttackedBy(int sq, int attackerSide) {
    final r = sq >> 3;
    final c = sq & 7;

    // Pawns
    final pr = attackerSide == 1 ? r + 1 : r - 1;
    final pawnCode = attackerSide;
    if (pr >= 0 && pr < 8) {
      if (c > 0 && _board[(pr << 3) | (c - 1)] == pawnCode) return true;
      if (c < 7 && _board[(pr << 3) | (c + 1)] == pawnCode) return true;
    }

    // Knights
    final knightCode = attackerSide * 2;
    for (var k = 0; k < 8; k++) {
      final nr = r + _knightDr[k];
      final nc = c + _knightDc[k];
      if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        if (_board[(nr << 3) | nc] == knightCode) return true;
      }
    }

    // King
    final kingCode = attackerSide * 6;
    for (var k = 0; k < 8; k++) {
      final nr = r + _kingDr[k];
      final nc = c + _kingDc[k];
      if (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        if (_board[(nr << 3) | nc] == kingCode) return true;
      }
    }

    // Diagonals (Bishop / Queen)
    final bishopCode = attackerSide * 3;
    final queenCode = attackerSide * 5;
    for (var d = 0; d < 4; d++) {
      var nr = r + _bishopDr[d];
      var nc = c + _bishopDc[d];
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = _board[(nr << 3) | nc];
        if (p != 0) {
          if (p == bishopCode || p == queenCode) return true;
          break;
        }
        nr += _bishopDr[d];
        nc += _bishopDc[d];
      }
    }

    // Orthogonals (Rook / Queen)
    final rookCode = attackerSide * 4;
    for (var d = 0; d < 4; d++) {
      var nr = r + _rookDr[d];
      var nc = c + _rookDc[d];
      while (nr >= 0 && nr < 8 && nc >= 0 && nc < 8) {
        final p = _board[(nr << 3) | nc];
        if (p != 0) {
          if (p == rookCode || p == queenCode) return true;
          break;
        }
        nr += _rookDr[d];
        nc += _rookDc[d];
      }
    }

    return false;
  }

  bool _hasNonPawnMaterial(int side) {
    for (var i = 0; i < 64; i++) {
      final p = _board[i];
      if (side == 1) {
        if (p >= 2 && p <= 5) return true;
      } else {
        if (p <= -2 && p >= -5) return true;
      }
    }
    return false;
  }

  bool _isRepetition() {
    if (_hashHistory.length < 4) return false;
    final current = _hash;
    var count = 0;
    // Check back to last irreversible move (bounded by halfMove clock)
    final start = (_hashHistory.length - 1 - _halfMove).clamp(0, _hashHistory.length);
    for (var i = _hashHistory.length - 3; i >= start; i -= 2) {
      if (_hashHistory[i] == current) {
        count++;
        if (count >= 1) return true;
      }
    }
    return false;
  }

  void _loadBoard(ChessBoardState state) {
    for (var i = 0; i < 64; i++) {
      final p = state.squares[i];
      _board[i] = p?.signedCode ?? 0;
      if (p != null && p.type == PieceType.king) {
        if (p.color.isWhite) {
          _whiteKingSq = i;
        } else {
          _blackKingSq = i;
        }
      }
    }
    _side = state.turn.isWhite ? 1 : -1;
    _castling = state.castlingRights.mask;
    _ep = state.enPassantTarget?.index ?? -1;
    _halfMove = state.halfMoveClock;
    _hash = state.zobristKey;

    _hashHistory
      ..clear()
      ..addAll(state.positionKeys);
  }

  void _clearHeuristics() {
    _killers1.fillRange(0, _killers1.length, 0);
    _killers2.fillRange(0, _killers2.length, 0);
    for (var i = 0; i < _historyTable.length; i++) {
      _historyTable[i] >>= 2;
    }
  }

  String _packedToUci(int move) {
    final from = Square.fromIndex(_moveFrom(move));
    final to = Square.fromIndex(_moveTo(move));
    final promoCode = _movePromo(move);
    final promoLetter = switch (promoCode) {
      2 => 'n',
      3 => 'b',
      4 => 'r',
      5 => 'q',
      _ => '',
    };
    return '${from.notation}${to.notation}$promoLetter';
  }
}
