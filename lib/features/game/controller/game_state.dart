import '../../../data/models/match_rules.dart';
import '../../../data/models/saved_match.dart';
import '../../../engine/engine.dart';

/// Active play mode for a Chess match.
enum GameMode {
  vsAi,
  localTwoPlayer,
  nearbyP2p,
}

/// Simple parameterless in-game toast notice categories.
enum SimpleNoticeType {
  check,
  undoRequested,
  undoDeclinedBySelf,
  undoDeclinedByPeer,
  undoApplied,
  drawOffered,
  drawDeclinedBySelf,
  drawDeclinedByPeer,
  rematchRequested,
  rematchDeclinedBySelf,
  rematchDeclinedByPeer,
  peerLeft,
  peerDisconnected,
}

/// Locale-agnostic structured notice rendered by the UI via `AppStrings`.
sealed class GameNotice {
  const GameNotice();
}

final class RandomColorAssignedNotice extends GameNotice {
  const RandomColorAssignedNotice({required this.isWhite});
  final bool isWhite;
}

final class P2pConnectedNotice extends GameNotice {
  const P2pConnectedNotice({required this.isWhite});
  final bool isWhite;
}

final class P2pRematchStartedNotice extends GameNotice {
  const P2pRematchStartedNotice({required this.isWhite});
  final bool isWhite;
}

final class HintSuggestedNotice extends GameNotice {
  const HintSuggestedNotice(this.notation);
  final String notation;
}

final class SimpleGameNotice extends GameNotice {
  const SimpleGameNotice(this.type);
  final SimpleNoticeType type;
}

/// Pending human pawn promotion coordinates awaiting piece selection.
class PendingPromotion {
  const PendingPromotion({
    required this.from,
    required this.to,
    required this.color,
  });

  final Square from;
  final Square to;
  final ChessColor color;
}

/// Immutable UI state for an active or finished Chess match.
class GameState {
  const GameState({
    required this.board,
    required this.difficulty,
    required this.humanColor,
    this.mode = GameMode.vsAi,
    this.colorPreference = ColorPreference.white,
    this.rules = const MatchRules(),
    this.undosUsed = 0,
    this.whiteRemainingSeconds,
    this.blackRemainingSeconds,
    this.result = GameResult.ongoing,
    this.isAiThinking = false,
    this.canForceAiMove = false,
    this.aiLongThinkCount = 0,
    this.isHintLoading = false,
    this.selectedSquare,
    this.legalMovesForSelected = const [],
    this.pendingPromotion,
    this.hintMove,
    this.replayMoveCount,
    this.boardFlipped = false,
    this.notice,
    this.noticeToken = 0,
    // Nearby P2P fields
    this.isHost = false,
    this.localPlayerName = 'Host',
    this.opponentName = 'Guest',
    this.isOpponentDisconnected = false,
    this.hasIncomingUndoRequest = false,
    this.isWaitingUndoResponse = false,
    this.hasIncomingDrawOffer = false,
    this.isWaitingDrawResponse = false,
    this.hasIncomingRematchRequest = false,
    this.isWaitingRematchResponse = false,
  });

  factory GameState.initial({
    GameMode mode = GameMode.vsAi,
    AiDifficulty difficulty = AiDifficulty.intermediate,
    ChessColor humanColor = ChessColor.white,
    ColorPreference colorPreference = ColorPreference.white,
    MatchRules rules = const MatchRules(),
  }) =>
      GameState(
        board: ChessBoardState.initial(),
        mode: mode,
        difficulty: difficulty,
        humanColor: humanColor,
        colorPreference: colorPreference,
        rules: rules,
        whiteRemainingSeconds:
            rules.useTimeLimit ? rules.initialTimeSeconds : null,
        blackRemainingSeconds:
            rules.useTimeLimit ? rules.initialTimeSeconds : null,
        boardFlipped: mode != GameMode.localTwoPlayer && humanColor.isBlack,
      );

  final ChessBoardState board;
  final GameMode mode;
  final AiDifficulty difficulty;
  final ChessColor humanColor;
  final ColorPreference colorPreference;
  final MatchRules rules;
  final int undosUsed;

  /// Remaining Chess clock seconds for White & Black (`null` if timer is off).
  final int? whiteRemainingSeconds;
  final int? blackRemainingSeconds;

  final GameResult result;
  final bool isAiThinking;

  /// True once the AI has been thinking past the adaptive threshold (10s initially,
  /// then 5s after 2+ long-think turns), revealing the "바로 두기" action.
  final bool canForceAiMove;

  /// Number of times AI thought slowly (>=5s) in the current match.
  final int aiLongThinkCount;

  final bool isHintLoading;

  /// Adaptive delay before offering the "바로 두기" button:
  /// 10s initially; drops to 5s once AI has thought slowly 2+ times.
  Duration get forceAiMoveDelay => aiLongThinkCount >= 2
      ? const Duration(seconds: 5)
      : const Duration(seconds: 10);

  final Square? selectedSquare;
  final List<ChessMove> legalMovesForSelected;
  final PendingPromotion? pendingPromotion;
  final ChessMove? hintMove;

  /// Non-null while scrubbing post-game replay (`0..board.moveCount`).
  final int? replayMoveCount;

  /// True when Black is rendered at the bottom of the board.
  final bool boardFlipped;

  final GameNotice? notice;
  final int noticeToken;

  // Nearby P2P state
  final bool isHost;
  final String localPlayerName;
  final String opponentName;
  final bool isOpponentDisconnected;
  final bool hasIncomingUndoRequest;
  final bool isWaitingUndoResponse;
  final bool hasIncomingDrawOffer;
  final bool isWaitingDrawResponse;
  final bool hasIncomingRematchRequest;
  final bool isWaitingRematchResponse;

  ChessColor get aiColor => humanColor.opponent;
  ChessColor get currentTurn => board.turn;
  bool get isGameOver => result.status.isFinished;
  bool get isReplaying => replayMoveCount != null;
  bool get isLocalTwoPlayer => mode == GameMode.localTwoPlayer;
  bool get isNearbyP2p => mode == GameMode.nearbyP2p;

  ChessColor get activeControlColor =>
      isLocalTwoPlayer ? currentTurn : humanColor;

  bool get isHumanTurn {
    if (isGameOver || isReplaying || pendingPromotion != null) return false;
    if (isLocalTwoPlayer) return true;
    if (isNearbyP2p) {
      return !isOpponentDisconnected && currentTurn == humanColor;
    }
    return !isAiThinking && currentTurn == humanColor;
  }

  Set<Square> get legalTargetSquares => {
        for (final m in legalMovesForSelected) m.to,
      };

  /// Remaining undos (`null` means unlimited).
  int? get remainingUndos {
    final max = rules.undoLimit.maxCount;
    if (max == null) return null;
    return (max - undosUsed).clamp(0, max);
  }

  /// Board snapshot currently displayed on screen (supports post-game replay).
  ChessBoardState get displayBoard {
    final step = replayMoveCount;
    if (step == null || step >= board.moveCount) {
      return board;
    }
    const ruleEngine = ChessRuleEngine();
    return ruleEngine.undo(board, steps: board.moveCount - step);
  }

  /// Square of the king currently in check on [displayBoard], or `null`.
  Square? get checkedKingSquare {
    final shown = displayBoard;
    const ruleEngine = ChessRuleEngine();
    if (ruleEngine.isInCheck(shown, shown.turn)) {
      return shown.findKing(shown.turn);
    }
    return null;
  }

  bool get canUndo {
    if (board.isEmpty || isReplaying || isGameOver) return false;
    final left = remainingUndos;
    if (left != null && left <= 0) return false;
    if (isNearbyP2p) {
      return !isOpponentDisconnected &&
          !isWaitingUndoResponse &&
          !hasIncomingUndoRequest;
    }
    if (!isLocalTwoPlayer && humanColor.isBlack && board.moveCount <= 1) {
      return false;
    }
    return true;
  }

  GameState copyWith({
    ChessBoardState? board,
    GameMode? mode,
    AiDifficulty? difficulty,
    ChessColor? humanColor,
    ColorPreference? colorPreference,
    MatchRules? rules,
    int? undosUsed,
    int? whiteRemainingSeconds,
    int? blackRemainingSeconds,
    bool clearClocks = false,
    GameResult? result,
    bool? isAiThinking,
    bool? canForceAiMove,
    int? aiLongThinkCount,
    bool? isHintLoading,
    Square? selectedSquare,
    bool clearSelection = false,
    List<ChessMove>? legalMovesForSelected,
    PendingPromotion? pendingPromotion,
    bool clearPendingPromotion = false,
    ChessMove? hintMove,
    bool clearHintMove = false,
    int? replayMoveCount,
    bool clearReplay = false,
    bool? boardFlipped,
    GameNotice? notice,
    int? noticeToken,
    bool? isHost,
    String? localPlayerName,
    String? opponentName,
    bool? isOpponentDisconnected,
    bool? hasIncomingUndoRequest,
    bool? isWaitingUndoResponse,
    bool? hasIncomingDrawOffer,
    bool? isWaitingDrawResponse,
    bool? hasIncomingRematchRequest,
    bool? isWaitingRematchResponse,
  }) =>
      GameState(
        board: board ?? this.board,
        mode: mode ?? this.mode,
        difficulty: difficulty ?? this.difficulty,
        humanColor: humanColor ?? this.humanColor,
        colorPreference: colorPreference ?? this.colorPreference,
        rules: rules ?? this.rules,
        undosUsed: undosUsed ?? this.undosUsed,
        whiteRemainingSeconds: clearClocks
            ? null
            : (whiteRemainingSeconds ?? this.whiteRemainingSeconds),
        blackRemainingSeconds: clearClocks
            ? null
            : (blackRemainingSeconds ?? this.blackRemainingSeconds),
        result: result ?? this.result,
        isAiThinking: isAiThinking ?? this.isAiThinking,
        canForceAiMove: canForceAiMove ?? this.canForceAiMove,
        aiLongThinkCount: aiLongThinkCount ?? this.aiLongThinkCount,
        isHintLoading: isHintLoading ?? this.isHintLoading,
        selectedSquare:
            clearSelection ? null : (selectedSquare ?? this.selectedSquare),
        legalMovesForSelected: clearSelection
            ? const []
            : (legalMovesForSelected ?? this.legalMovesForSelected),
        pendingPromotion: clearPendingPromotion
            ? null
            : (pendingPromotion ?? this.pendingPromotion),
        hintMove: clearHintMove ? null : (hintMove ?? this.hintMove),
        replayMoveCount:
            clearReplay ? null : (replayMoveCount ?? this.replayMoveCount),
        boardFlipped: boardFlipped ?? this.boardFlipped,
        notice: notice ?? this.notice,
        noticeToken: noticeToken ?? this.noticeToken,
        isHost: isHost ?? this.isHost,
        localPlayerName: localPlayerName ?? this.localPlayerName,
        opponentName: opponentName ?? this.opponentName,
        isOpponentDisconnected:
            isOpponentDisconnected ?? this.isOpponentDisconnected,
        hasIncomingUndoRequest:
            hasIncomingUndoRequest ?? this.hasIncomingUndoRequest,
        isWaitingUndoResponse:
            isWaitingUndoResponse ?? this.isWaitingUndoResponse,
        hasIncomingDrawOffer:
            hasIncomingDrawOffer ?? this.hasIncomingDrawOffer,
        isWaitingDrawResponse:
            isWaitingDrawResponse ?? this.isWaitingDrawResponse,
        hasIncomingRematchRequest:
            hasIncomingRematchRequest ?? this.hasIncomingRematchRequest,
        isWaitingRematchResponse:
            isWaitingRematchResponse ?? this.isWaitingRematchResponse,
      );
}
