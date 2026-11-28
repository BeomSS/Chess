import 'dart:async';
import 'dart:isolate';

import '../model/chess_board_state.dart';
import '../model/chess_color.dart';
import '../model/chess_move.dart';
import '../rules/chess_rule_engine.dart';
import 'ai_difficulty.dart';
import 'dart_chess_ai_engine.dart';
import 'move_source.dart';

/// Runs [DartChessAiEngine] in a dedicated background [Isolate] with:
/// - Zero-replay FEN + Zobrist position key handoff (instant worker startup)
/// - Live best-move streaming for instant [forceMoveNow] ("바로 두기") support
/// - `onError` / `onExit` crash recovery & hard safety watchdog so UI never hangs
class IsolateAiRunner implements MoveSource {
  IsolateAiRunner({
    required this.aiColor,
    required this.difficulty,
    this.remainingClockSeconds,
    this.enforceMinDelay = true,
  });

  final ChessColor aiColor;
  final AiDifficulty difficulty;

  /// Optional remaining clock time (seconds) for the AI side.
  final int? remainingClockSeconds;
  final bool enforceMinDelay;

  Isolate? _activeIsolate;
  ReceivePort? _receivePort;
  ReceivePort? _errorPort;
  ReceivePort? _exitPort;
  Timer? _watchdogTimer;
  Completer<String?>? _pendingCompleter;
  String? _latestBestUci;
  bool _cancelled = false;
  bool _forcedNow = false;

  @override
  Future<ChessMove?> nextMove(ChessBoardState board) async {
    cancel();
    _cancelled = false;
    _forcedNow = false;
    _latestBestUci = null;

    const ruleEngine = ChessRuleEngine();
    final legalMoves = ruleEngine.generateLegalMoves(board);
    if (legalMoves.isEmpty) return null;
    if (legalMoves.length == 1) {
      if (enforceMinDelay) {
        await Future<void>.delayed(
          Duration(milliseconds: difficulty.minDisplayDelayMs),
        );
      }
      return _cancelled ? null : legalMoves.first;
    }

    final stopwatch = Stopwatch()..start();
    final receivePort = ReceivePort();
    final errorPort = ReceivePort();
    final exitPort = ReceivePort();
    final completer = Completer<String?>();

    _receivePort = receivePort;
    _errorPort = errorPort;
    _exitPort = exitPort;
    _pendingCompleter = completer;

    // Adapt search time safely when clock is low; always enforce difficulty cap
    // even when the match clock is disabled.
    int effectiveBudgetMs = difficulty.maxThinkMs;
    if (remainingClockSeconds != null) {
      final remMs = remainingClockSeconds! * 1000;
      if (remMs < 8000) {
        effectiveBudgetMs = (remMs * 0.15).round().clamp(140, 500);
      } else if (remMs < 30000) {
        effectiveBudgetMs = difficulty.maxThinkMs.clamp(200, 850);
      }
    }

    // Only build opening key during the first 10 plies of a standard game.
    String? openingKey;
    if (difficulty.useOpeningBook && board.history.length <= 10) {
      final ucis = [for (final m in board.history) m.uci];
      final standardBoard = ucis.isEmpty
          ? ChessBoardState.initial()
          : ruleEngine.replayUciMoves(ucis);
      if (standardBoard.zobristKey == board.zobristKey) {
        openingKey = ucis.join(' ');
      }
    }

    final request = _IsolateChessAiRequest(
      sendPort: receivePort.sendPort,
      fen: board.toFen(),
      positionKeys: List<int>.from(board.positionKeys),
      openingKey: openingKey,
      aiColorCode: aiColor.code,
      difficultyIndex: difficulty.index,
      maxThinkMsOverride: effectiveBudgetMs,
    );

    void finishWith(String? uci) {
      if (!completer.isCompleted) {
        completer.complete(uci);
      }
      _cleanupWorker();
    }

    receivePort.listen((message) {
      if (message is List && message.length == 2) {
        final kind = message[0];
        final payload = message[1];
        if (kind == 'best' && payload is String && payload.isNotEmpty) {
          _latestBestUci = payload;
          return;
        }
        if (kind == 'done') {
          final finalUci =
              (payload is String && payload.isNotEmpty) ? payload : _latestBestUci;
          finishWith(finalUci);
          return;
        }
      } else if (message is String && message.isNotEmpty) {
        finishWith(message);
      }
    });

    errorPort.listen((_) {
      finishWith(_latestBestUci ?? legalMoves.first.uci);
    });

    exitPort.listen((_) {
      if (!completer.isCompleted) {
        finishWith(_latestBestUci ?? legalMoves.first.uci);
      }
    });

    // Generous safety watchdog so an unexpected device stall can never hang forever,
    // while still allowing the 10s / 5s "바로 두기" UX to operate naturally.
    _watchdogTimer = Timer(const Duration(seconds: 30), () {
      if (!completer.isCompleted && !_cancelled) {
        finishWith(_latestBestUci ?? legalMoves.first.uci);
      }
    });

    try {
      final isolate = await Isolate.spawn(
        _chessAiWorkerEntry,
        request,
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
      );
      if (_cancelled) {
        isolate.kill(priority: Isolate.immediate);
        _cleanupWorker();
        return null;
      }
      _activeIsolate = isolate;
    } catch (_) {
      _cleanupWorker();
      if (!completer.isCompleted) {
        completer.complete(legalMoves.first.uci);
      }
    }

    final uci = await completer.future;
    if (_cancelled) return null;

    if (enforceMinDelay && !_forcedNow) {
      final targetDelayMs = remainingClockSeconds != null &&
              remainingClockSeconds! <= 10
          ? 120
          : difficulty.minDisplayDelayMs;
      final remaining = targetDelayMs - stopwatch.elapsedMilliseconds;
      if (remaining > 0) {
        await Future<void>.delayed(Duration(milliseconds: remaining));
        if (_cancelled) return null;
      }
    }

    if (uci != null && uci.isNotEmpty) {
      final found = ruleEngine.findMoveByUci(board, uci);
      if (found != null) return found;
    }
    return legalMoves.first;
  }

  @override
  void forceMoveNow() {
    if (_cancelled) return;
    _forcedNow = true;
    final pending = _pendingCompleter;
    _cleanupWorker();
    if (pending != null && !pending.isCompleted) {
      // Complete with the latest streamed best move (or empty string to trigger
      // instant legal-move fallback in nextMove without cancelling the turn).
      pending.complete(_latestBestUci ?? '');
    }
  }

  @override
  void cancel() {
    _cancelled = true;
    _cleanupWorker();
    final pending = _pendingCompleter;
    _pendingCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(null);
    }
  }

  void _cleanupWorker() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    _activeIsolate?.kill(priority: Isolate.immediate);
    _activeIsolate = null;
    _receivePort?.close();
    _receivePort = null;
    _errorPort?.close();
    _errorPort = null;
    _exitPort?.close();
    _exitPort = null;
  }
}

class _IsolateChessAiRequest {
  const _IsolateChessAiRequest({
    required this.sendPort,
    required this.fen,
    required this.positionKeys,
    this.openingKey,
    required this.aiColorCode,
    required this.difficultyIndex,
    this.maxThinkMsOverride,
  });

  final SendPort sendPort;
  final String fen;
  final List<int> positionKeys;
  final String? openingKey;
  final int aiColorCode;
  final int difficultyIndex;
  final int? maxThinkMsOverride;
}

void _chessAiWorkerEntry(_IsolateChessAiRequest req) {
  try {
    const ruleEngine = ChessRuleEngine();
    final board = ChessBoardState.fromFen(
      req.fen,
      positionKeys: req.positionKeys,
    );

    final engine = DartChessAiEngine(ruleEngine: ruleEngine);
    final best = engine.findBestMoveSync(
      board: board,
      aiColor: ChessColor.fromCode(req.aiColorCode),
      difficulty: AiDifficulty.values[req.difficultyIndex],
      maxThinkMsOverride: req.maxThinkMsOverride,
      openingKeyOverride: req.openingKey,
      onBestMoveFound: (uci) => req.sendPort.send(['best', uci]),
    );

    req.sendPort.send(['done', best?.uci ?? '']);
  } catch (_) {
    req.sendPort.send(['done', '']);
  }
}
