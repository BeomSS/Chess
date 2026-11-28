import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/match_rules.dart';
import '../../../data/models/saved_match.dart';
import '../../../engine/engine.dart';
import '../../../multiplayer/multiplayer.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../shared/services/sound_service.dart';
import 'game_state.dart';

final gameControllerProvider =
    NotifierProvider<GameController, GameState>(GameController.new);

class GameController extends Notifier<GameState> {
  static const ChessRuleEngine _ruleEngine = ChessRuleEngine();

  MoveSource? _activeAiSource;
  MoveSource? _activeHintSource;
  Timer? _clockTimer;
  Timer? _forceMoveOfferTimer;
  Timer? _longThinkMarkerTimer;
  int _sessionGeneration = 0;

  // Nearby P2P active transport & subscriptions
  MatchTransport? _p2pTransport;
  StreamSubscription<MatchPacket>? _p2pPacketSub;
  StreamSubscription<TransportConnectionState>? _p2pStateSub;

  @override
  GameState build() {
    ref.onDispose(() {
      _stopClock();
      _cancelAllWorkers();
      _detachP2pTransport(closeTransport: true);
    });
    return GameState.initial();
  }

  /// Starts a fresh AI Chess match.
  void startNewGame({
    required AiDifficulty difficulty,
    required ColorPreference colorPreference,
    required MatchRules rules,
  }) {
    _stopClock();
    _cancelAllWorkers();
    _detachP2pTransport(closeTransport: true);
    _sessionGeneration++;

    final ChessColor resolvedColor;
    GameNotice? notice;
    if (colorPreference == ColorPreference.random) {
      final pickWhite = ref.read(randomProvider).nextBool();
      resolvedColor = pickWhite ? ChessColor.white : ChessColor.black;
      notice = RandomColorAssignedNotice(isWhite: pickWhite);
    } else {
      resolvedColor = colorPreference == ColorPreference.black
          ? ChessColor.black
          : ChessColor.white;
    }

    state = GameState(
      board: ChessBoardState.initial(),
      mode: GameMode.vsAi,
      difficulty: difficulty,
      humanColor: resolvedColor,
      colorPreference: colorPreference,
      rules: rules,
      undosUsed: 0,
      whiteRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      blackRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      result: GameResult.ongoing,
      boardFlipped: resolvedColor.isBlack,
      notice: notice,
      noticeToken: notice != null ? state.noticeToken + 1 : state.noticeToken,
    );

    ref.read(savedMatchProvider.notifier).clear();
    _startClock();

    if (resolvedColor.isBlack) {
      _triggerAiTurn();
    }
  }

  /// Starts a local pass-and-play 2-player match on one device.
  void startLocalTwoPlayerGame({required MatchRules rules}) {
    _stopClock();
    _cancelAllWorkers();
    _detachP2pTransport(closeTransport: true);
    _sessionGeneration++;

    state = GameState(
      board: ChessBoardState.initial(),
      mode: GameMode.localTwoPlayer,
      difficulty: state.difficulty,
      humanColor: ChessColor.white,
      colorPreference: ColorPreference.white,
      rules: rules,
      undosUsed: 0,
      whiteRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      blackRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      result: GameResult.ongoing,
      boardFlipped: false,
    );

    _startClock();
  }

  /// Starts a serverless nearby Wi-Fi / Hotspot P2P match over [transport].
  void startNearbyP2pGame({
    required MatchTransport transport,
    required bool isHost,
    required ChessColor localColor,
    required ColorPreference hostColorPreference,
    required MatchRules rules,
    required String localName,
    required String opponentName,
  }) {
    _stopClock();
    _cancelAllWorkers();
    _detachP2pTransport(closeTransport: false);
    _sessionGeneration++;

    _p2pTransport = transport;
    _p2pPacketSub = transport.incomingPackets.listen(_handlePeerPacket);
    _p2pStateSub = transport.connectionState.listen(_handleTransportState);

    final colorNotice = P2pConnectedNotice(isWhite: localColor.isWhite);

    state = GameState(
      board: ChessBoardState.initial(),
      mode: GameMode.nearbyP2p,
      difficulty: state.difficulty,
      humanColor: localColor,
      colorPreference: hostColorPreference,
      rules: rules,
      undosUsed: 0,
      whiteRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      blackRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      result: GameResult.ongoing,
      boardFlipped: localColor.isBlack,
      isHost: isHost,
      localPlayerName: localName,
      opponentName: opponentName,
      isOpponentDisconnected: false,
      notice: colorNotice,
      noticeToken: state.noticeToken + 1,
    );

    _startClock();
  }

  /// Restores an auto-saved offline AI match from [SavedMatch].
  void resumeMatch(SavedMatch saved) {
    _stopClock();
    _cancelAllWorkers();
    _detachP2pTransport(closeTransport: true);
    _sessionGeneration++;

    final board = saved.toBoardState(ruleEngine: _ruleEngine);
    final result = _ruleEngine.checkResult(board);

    state = GameState(
      board: board,
      mode: GameMode.vsAi,
      difficulty: saved.difficulty,
      humanColor: saved.humanColor,
      colorPreference: saved.colorPreference,
      rules: saved.rules,
      undosUsed: saved.undosUsed,
      whiteRemainingSeconds: saved.rules.useTimeLimit
          ? (saved.whiteRemainingSeconds ?? saved.rules.initialTimeSeconds)
          : null,
      blackRemainingSeconds: saved.rules.useTimeLimit
          ? (saved.blackRemainingSeconds ?? saved.rules.initialTimeSeconds)
          : null,
      result: result,
      boardFlipped: saved.humanColor.isBlack,
    );

    if (!result.status.isFinished) {
      _startClock();
      if (board.turn == state.aiColor) {
        _triggerAiTurn();
      }
    }
  }

  /// Restarts the current match (or requests rematch in P2P mode).
  void restart() {
    if (state.isNearbyP2p) {
      requestP2pRematch();
    } else if (state.isLocalTwoPlayer) {
      startLocalTwoPlayerGame(rules: state.rules);
    } else {
      startNewGame(
        difficulty: state.difficulty,
        colorPreference: state.colorPreference,
        rules: state.rules,
      );
    }
  }

  /// Toggles manual board orientation flip.
  void toggleFlipBoard() {
    _triggerHaptic(selection: true);
    state = state.copyWith(boardFlipped: !state.boardFlipped);
  }

  /// Stops clocks, cancels AI workers, and notifies peer when leaving screen.
  void pauseAndLeave() {
    _stopClock();
    _cancelAllWorkers();
    if (state.isNearbyP2p) {
      _sendPacketBestEffort(const LeavePacket());
      _detachP2pTransport(closeTransport: true);
      return;
    }
    if (!state.isLocalTwoPlayer && !state.isGameOver && state.board.isNotEmpty) {
      _persistProgress(state.board, undosUsed: state.undosUsed);
    }
  }

  /// Handles tap on a board square.
  void onSquareTapped(Square square) {
    if (!state.isHumanTurn) return;

    final selected = state.selectedSquare;
    if (selected != null) {
      // Tapping the same square deselects
      if (selected == square) {
        state = state.copyWith(clearSelection: true);
        return;
      }

      // Check if square is a legal destination for the selected piece
      final matching = state.legalMovesForSelected
          .where((m) => m.to == square)
          .toList(growable: false);
      if (matching.isNotEmpty) {
        _initiateHumanMove(matching);
        return;
      }
    }

    // Otherwise try selecting a friendly piece
    final piece = state.board.pieceAt(square);
    if (piece != null && piece.color == state.activeControlColor) {
      final legal = _ruleEngine.legalMovesFrom(state.board, square);
      _triggerHaptic(selection: true);
      state = state.copyWith(
        selectedSquare: square,
        legalMovesForSelected: legal,
      );
    } else if (selected != null) {
      _playSound((s) => s.playIllegal());
      state = state.copyWith(clearSelection: true);
    }
  }

  /// Selects a friendly piece when drag starts so legal targets highlight live.
  void onPieceDragStart(Square from) {
    if (!state.isHumanTurn) return;
    final piece = state.board.pieceAt(from);
    if (piece == null || piece.color != state.activeControlColor) return;
    final legal = _ruleEngine.legalMovesFrom(state.board, from);
    _triggerHaptic(selection: true);
    state = state.copyWith(
      selectedSquare: from,
      legalMovesForSelected: legal,
    );
  }

  /// Attempts to commit a dragged move from [from] to [to].
  void onPieceDragDrop(Square from, Square to) {
    if (!state.isHumanTurn) return;
    final legal = _ruleEngine.legalMovesFrom(state.board, from);
    final matching = legal.where((m) => m.to == to).toList(growable: false);
    if (matching.isNotEmpty) {
      _initiateHumanMove(matching);
    } else {
      _playSound((s) => s.playIllegal());
    }
  }

  void _initiateHumanMove(List<ChessMove> matchingMoves) {
    if (matchingMoves.length > 1 && matchingMoves.first.isPromotion) {
      final sample = matchingMoves.first;
      state = state.copyWith(
        pendingPromotion: PendingPromotion(
          from: sample.from,
          to: sample.to,
          color: sample.movedPiece.color,
        ),
      );
      return;
    }
    _commitHumanMove(matchingMoves.first);
  }

  /// Completes a pending human pawn promotion with the chosen [pieceType].
  void completePromotion(PieceType? pieceType) {
    final pending = state.pendingPromotion;
    if (pending == null) return;
    if (pieceType == null) {
      state = state.copyWith(clearPendingPromotion: true, clearSelection: true);
      return;
    }

    final legal = _ruleEngine.legalMovesFrom(state.board, pending.from);
    final chosen = legal.where(
      (m) => m.to == pending.to && m.promotion == pieceType,
    );
    if (chosen.isEmpty) {
      state = state.copyWith(clearPendingPromotion: true, clearSelection: true);
      return;
    }

    state = state.copyWith(clearPendingPromotion: true);
    _commitHumanMove(chosen.first);
  }

  /// Resigns the current match.
  void resign() {
    if (state.isGameOver || state.isReplaying) return;
    final resigningColor =
        state.isLocalTwoPlayer ? state.currentTurn : state.humanColor;
    final winner = resigningColor.opponent;

    if (state.isNearbyP2p) {
      _sendPacketBestEffort(ResignPacket(resigningColor: resigningColor));
    }

    _stopClock();
    _cancelAllWorkers();
    _sessionGeneration++;

    final resignResult = GameResult.resignation(winner: winner);
    state = state.copyWith(
      result: resignResult,
      isAiThinking: false,
      isHintLoading: false,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      hasIncomingUndoRequest: false,
      isWaitingUndoResponse: false,
      hasIncomingDrawOffer: false,
      isWaitingDrawResponse: false,
    );
    _onMatchFinished(resignResult.status);
  }

  /// Offers a draw in Nearby P2P mode.
  void offerP2pDraw() {
    if (!state.isNearbyP2p ||
        state.isGameOver ||
        state.isOpponentDisconnected ||
        state.isWaitingDrawResponse) {
      return;
    }
    _sendPacketBestEffort(const DrawOfferPacket());
    state = state.copyWith(
      isWaitingDrawResponse: true,
      notice: const SimpleGameNotice(SimpleNoticeType.drawOffered),
      noticeToken: state.noticeToken + 1,
    );
  }

  /// Accepts or declines an incoming P2P draw offer.
  void respondToDrawOffer(bool accepted) {
    if (!state.isNearbyP2p || !state.hasIncomingDrawOffer) return;
    _sendPacketBestEffort(DrawResponsePacket(accepted: accepted));

    if (accepted) {
      _applyAgreedDraw();
    } else {
      state = state.copyWith(
        hasIncomingDrawOffer: false,
        notice: const SimpleGameNotice(SimpleNoticeType.drawDeclinedBySelf),
        noticeToken: state.noticeToken + 1,
      );
    }
  }

  void _applyAgreedDraw() {
    _stopClock();
    final drawResult = GameResult.draw(GameEndReason.agreement);
    state = state.copyWith(
      result: drawResult,
      clearSelection: true,
      clearPendingPromotion: true,
      hasIncomingDrawOffer: false,
      isWaitingDrawResponse: false,
    );
    _onMatchFinished(drawResult.status);
  }

  /// Computes a recommended move for the human player in AI mode.
  Future<void> requestHint() async {
    if (state.isLocalTwoPlayer ||
        state.isNearbyP2p ||
        !state.isHumanTurn ||
        state.isHintLoading) {
      return;
    }

    _cancelHint();
    final generation = _sessionGeneration;
    final boardSnapshot = state.board;
    final humanColor = state.humanColor;

    final factory = ref.read(aiMoveSourceFactoryProvider);
    final source = factory(
      aiColor: humanColor,
      difficulty: AiDifficulty.advanced,
      remainingClockSeconds: humanColor.isWhite
          ? state.whiteRemainingSeconds
          : state.blackRemainingSeconds,
    );
    _activeHintSource = source;

    state = state.copyWith(isHintLoading: true, clearHintMove: true);

    final suggested = await source.nextMove(boardSnapshot);
    if (generation != _sessionGeneration || !state.isHumanTurn) {
      return;
    }
    _activeHintSource = null;

    if (suggested == null) {
      state = state.copyWith(isHintLoading: false);
      return;
    }

    // Format SAN for the notice by dry-applying move
    final previewBoard = _ruleEngine.applyMove(boardSnapshot, suggested);
    final label = previewBoard.lastMove?.displayNotation ?? suggested.uci;

    _triggerHaptic(selection: true);
    state = state.copyWith(
      isHintLoading: false,
      hintMove: suggested,
      selectedSquare: suggested.from,
      legalMovesForSelected: _ruleEngine.legalMovesFrom(boardSnapshot, suggested.from),
      notice: HintSuggestedNotice(label),
      noticeToken: state.noticeToken + 1,
    );
  }

  /// Enters post-game move-by-move replay starting from move 1.
  void enterReplay() {
    if (!state.isGameOver || state.board.isEmpty) return;
    state = state.copyWith(
      replayMoveCount: 1,
      clearSelection: true,
      clearHintMove: true,
    );
  }

  void exitReplay() {
    if (!state.isReplaying) return;
    state = state.copyWith(clearReplay: true);
  }

  void setReplayStep(int moveCount) {
    if (!state.isReplaying) return;
    final clamped = moveCount.clamp(0, state.board.moveCount);
    if (clamped != state.replayMoveCount) {
      _triggerHaptic(selection: true);
      state = state.copyWith(replayMoveCount: clamped);
    }
  }

  void stepReplay(int delta) {
    final current = state.replayMoveCount;
    if (current == null) return;
    setReplayStep(current + delta);
  }

  /// Undoes locally, or sends an Undo consent request in Nearby P2P mode.
  void undo() {
    if (!state.canUndo) return;

    if (state.isNearbyP2p) {
      _sendPacketBestEffort(
        UndoRequestPacket(
          requesterColor: state.humanColor,
          currentMoveCount: state.board.moveCount,
        ),
      );
      state = state.copyWith(
        isWaitingUndoResponse: true,
        notice: const SimpleGameNotice(SimpleNoticeType.undoRequested),
        noticeToken: state.noticeToken + 1,
      );
      return;
    }

    final wasAiThinking = state.isAiThinking;
    _stopClock();
    _cancelAllWorkers();
    _sessionGeneration++;

    final board = state.board;
    final int stepsToUndo;
    if (state.isLocalTwoPlayer) {
      stepsToUndo = 1;
    } else if (wasAiThinking || board.turn == state.aiColor) {
      stepsToUndo = 1;
    } else {
      final maxSteps =
          state.humanColor.isBlack ? board.moveCount - 1 : board.moveCount;
      stepsToUndo = maxSteps >= 2 ? 2 : maxSteps;
    }

    if (stepsToUndo <= 0) return;

    final prevBoard = _ruleEngine.undo(board, steps: stepsToUndo);
    final nextUndosUsed = state.undosUsed + 1;
    final nextFlipped = state.isLocalTwoPlayer &&
            ref.read(settingsProvider).autoFlipLocal2p
        ? prevBoard.turn.isBlack
        : state.boardFlipped;

    _triggerHaptic(selection: true);
    state = state.copyWith(
      board: prevBoard,
      undosUsed: nextUndosUsed,
      result: GameResult.ongoing,
      isAiThinking: false,
      isHintLoading: false,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      clearReplay: true,
      boardFlipped: nextFlipped,
    );

    _startClock();

    if (!state.isLocalTwoPlayer) {
      if (prevBoard.isEmpty) {
        ref.read(savedMatchProvider.notifier).clear();
      } else {
        _persistProgress(prevBoard, undosUsed: nextUndosUsed);
      }
    }
  }

  void respondToUndoRequest(bool accepted) {
    if (!state.isNearbyP2p || !state.hasIncomingUndoRequest) return;
    _sendPacketBestEffort(UndoResponsePacket(accepted: accepted));

    if (accepted) {
      _applyAgreedP2pUndo();
    } else {
      state = state.copyWith(
        hasIncomingUndoRequest: false,
        notice: const SimpleGameNotice(SimpleNoticeType.undoDeclinedBySelf),
        noticeToken: state.noticeToken + 1,
      );
    }
  }

  void requestP2pRematch() {
    if (!state.isNearbyP2p ||
        state.isOpponentDisconnected ||
        state.isWaitingRematchResponse) {
      return;
    }
    _sendPacketBestEffort(const RematchRequestPacket());
    state = state.copyWith(
      isWaitingRematchResponse: true,
      notice: const SimpleGameNotice(SimpleNoticeType.rematchRequested),
      noticeToken: state.noticeToken + 1,
    );
  }

  void respondToRematchRequest(bool accepted) {
    if (!state.isNearbyP2p || !state.hasIncomingRematchRequest) return;
    _sendPacketBestEffort(RematchResponsePacket(accepted: accepted));

    if (!accepted) {
      state = state.copyWith(
        hasIncomingRematchRequest: false,
        notice: const SimpleGameNotice(SimpleNoticeType.rematchDeclinedBySelf),
        noticeToken: state.noticeToken + 1,
      );
      return;
    }

    state = state.copyWith(hasIncomingRematchRequest: false);
    if (state.isHost) {
      _hostStartP2pRematch();
    }
  }

  void _hostStartP2pRematch() {
    final ChessColor nextHostColor;
    if (state.colorPreference == ColorPreference.random) {
      nextHostColor =
          ref.read(randomProvider).nextBool() ? ChessColor.white : ChessColor.black;
    } else {
      // Alternate colors cleanly on rematch for fairness
      nextHostColor = state.humanColor.opponent;
    }

    final startPacket = MatchStartPacket(
      matchId: DateTime.now().millisecondsSinceEpoch.toString(),
      rules: state.rules,
      hostColor: nextHostColor,
      hostName: state.localPlayerName,
      guestName: state.opponentName,
    );
    _sendPacketBestEffort(startPacket);
    _resetP2pBoardForRematch(
      localColor: nextHostColor,
      rules: state.rules,
    );
  }

  void _resetP2pBoardForRematch({
    required ChessColor localColor,
    required MatchRules rules,
  }) {
    _stopClock();
    final notice = P2pRematchStartedNotice(isWhite: localColor.isWhite);

    state = state.copyWith(
      board: ChessBoardState.initial(),
      humanColor: localColor,
      rules: rules,
      undosUsed: 0,
      whiteRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      blackRemainingSeconds:
          rules.useTimeLimit ? rules.initialTimeSeconds : null,
      result: GameResult.ongoing,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      clearReplay: true,
      boardFlipped: localColor.isBlack,
      hasIncomingUndoRequest: false,
      isWaitingUndoResponse: false,
      hasIncomingDrawOffer: false,
      isWaitingDrawResponse: false,
      hasIncomingRematchRequest: false,
      isWaitingRematchResponse: false,
      notice: notice,
      noticeToken: state.noticeToken + 1,
    );

    _startClock();
  }

  void _applyAgreedP2pUndo() {
    if (state.board.isEmpty) {
      state = state.copyWith(
        hasIncomingUndoRequest: false,
        isWaitingUndoResponse: false,
      );
      return;
    }
    _stopClock();
    final prevBoard = _ruleEngine.undo(state.board, steps: 1);

    _triggerHaptic(selection: true);
    state = state.copyWith(
      board: prevBoard,
      undosUsed: state.undosUsed + 1,
      result: GameResult.ongoing,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      hasIncomingUndoRequest: false,
      isWaitingUndoResponse: false,
      notice: const SimpleGameNotice(SimpleNoticeType.undoApplied),
      noticeToken: state.noticeToken + 1,
    );
    _startClock();
  }

  void _handlePeerPacket(MatchPacket packet) {
    if (!state.isNearbyP2p) return;

    switch (packet) {
      case MovePacket():
        _handleRemoteMove(packet);
      case UndoRequestPacket():
        if (!state.isGameOver && state.board.isNotEmpty) {
          _triggerHaptic(selection: true);
          state = state.copyWith(hasIncomingUndoRequest: true);
        }
      case UndoResponsePacket():
        if (packet.accepted) {
          _applyAgreedP2pUndo();
        } else {
          state = state.copyWith(
            isWaitingUndoResponse: false,
            notice: const SimpleGameNotice(SimpleNoticeType.undoDeclinedByPeer),
            noticeToken: state.noticeToken + 1,
          );
        }
      case DrawOfferPacket():
        if (!state.isGameOver) {
          _triggerHaptic(selection: true);
          state = state.copyWith(hasIncomingDrawOffer: true);
        }
      case DrawResponsePacket():
        if (packet.accepted) {
          _applyAgreedDraw();
        } else {
          state = state.copyWith(
            isWaitingDrawResponse: false,
            notice: const SimpleGameNotice(SimpleNoticeType.drawDeclinedByPeer),
            noticeToken: state.noticeToken + 1,
          );
        }
      case ResignPacket():
        if (!state.isGameOver) {
          _stopClock();
          final resignResult =
              GameResult.resignation(winner: packet.resigningColor.opponent);
          state = state.copyWith(
            result: resignResult,
            clearSelection: true,
            clearPendingPromotion: true,
          );
          _onMatchFinished(resignResult.status);
        }
      case TimeoutPacket():
        if (!state.isGameOver) {
          _applyTimeout(packet.winner);
        }
      case RematchRequestPacket():
        if (state.isGameOver) {
          _triggerHaptic(selection: true);
          state = state.copyWith(hasIncomingRematchRequest: true);
        }
      case RematchResponsePacket():
        if (packet.accepted) {
          state = state.copyWith(isWaitingRematchResponse: false);
          if (state.isHost) {
            _hostStartP2pRematch();
          }
        } else {
          state = state.copyWith(
            isWaitingRematchResponse: false,
            notice:
                const SimpleGameNotice(SimpleNoticeType.rematchDeclinedByPeer),
            noticeToken: state.noticeToken + 1,
          );
        }
      case MatchStartPacket():
        if (!state.isHost) {
          _resetP2pBoardForRematch(
            localColor: packet.guestColor,
            rules: packet.rules,
          );
        }
      case LeavePacket():
        _onPeerDisconnected(const SimpleGameNotice(SimpleNoticeType.peerLeft));
      case HelloPacket():
      case MoveAckPacket():
      case PingPacket():
      case PongPacket():
        break;
    }
  }

  void _handleTransportState(TransportConnectionState next) {
    if (!state.isNearbyP2p) return;
    if (next == TransportConnectionState.disconnected ||
        next == TransportConnectionState.error) {
      if (!state.isOpponentDisconnected) {
        _onPeerDisconnected(
          const SimpleGameNotice(SimpleNoticeType.peerDisconnected),
        );
      }
    }
  }

  void _onPeerDisconnected(GameNotice notice) {
    _stopClock();
    state = state.copyWith(
      isOpponentDisconnected: true,
      hasIncomingUndoRequest: false,
      isWaitingUndoResponse: false,
      hasIncomingDrawOffer: false,
      isWaitingDrawResponse: false,
      hasIncomingRematchRequest: false,
      isWaitingRematchResponse: false,
      clearSelection: true,
      clearPendingPromotion: true,
      notice: notice,
      noticeToken: state.noticeToken + 1,
    );
  }

  void _handleRemoteMove(MovePacket packet) {
    if (state.isGameOver) return;
    if (packet.seq != state.board.moveCount + 1) return;
    if (packet.color != state.currentTurn) return;

    final move = _ruleEngine.findMoveByUci(state.board, packet.uci);
    if (move == null) return;

    _applyAndAdvanceMove(move, isRemote: true);
  }

  void _commitHumanMove(ChessMove move) {
    _cancelHint();
    if (state.isNearbyP2p) {
      _sendPacketBestEffort(
        MovePacket(
          seq: state.board.moveCount + 1,
          uci: move.uci,
          color: move.movedPiece.color,
        ),
      );
    }

    _applyAndAdvanceMove(move, isRemote: false);
  }

  void _applyAndAdvanceMove(
    ChessMove move, {
    required bool isRemote,
    bool isAiMove = false,
  }) {
    final moverColor = move.movedPiece.color;
    final nextBoard = _ruleEngine.applyMove(state.board, move);
    final result = _ruleEngine.checkResult(nextBoard);
    final opponentInCheck =
        !result.status.isFinished && _ruleEngine.isInCheck(nextBoard, nextBoard.turn);

    // Apply Fischer clock increment to the player who just moved
    var nextWhiteSec = state.whiteRemainingSeconds;
    var nextBlackSec = state.blackRemainingSeconds;
    if (state.rules.useTimeLimit && state.rules.incrementSeconds > 0) {
      if (moverColor.isWhite && nextWhiteSec != null) {
        nextWhiteSec += state.rules.incrementSeconds;
      } else if (moverColor.isBlack && nextBlackSec != null) {
        nextBlackSec += state.rules.incrementSeconds;
      }
    }

    // Play contextual sound & haptic feedback
    _playMoveAudioAndHaptic(
      move: move,
      inCheck: opponentInCheck,
      finished: result.status.isFinished,
    );

    if (result.status.isFinished) {
      _stopClock();
      state = state.copyWith(
        board: nextBoard,
        whiteRemainingSeconds: nextWhiteSec,
        blackRemainingSeconds: nextBlackSec,
        result: result,
        isAiThinking: false,
        isHintLoading: false,
        clearSelection: true,
        clearPendingPromotion: true,
        clearHintMove: true,
      );
      _onMatchFinished(result.status);
      return;
    }

    final nextFlipped = state.isLocalTwoPlayer &&
            ref.read(settingsProvider).autoFlipLocal2p
        ? nextBoard.turn.isBlack
        : state.boardFlipped;

    state = state.copyWith(
      board: nextBoard,
      whiteRemainingSeconds: nextWhiteSec,
      blackRemainingSeconds: nextBlackSec,
      result: result,
      isAiThinking: false,
      isHintLoading: false,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      boardFlipped: nextFlipped,
      notice: opponentInCheck
          ? const SimpleGameNotice(SimpleNoticeType.check)
          : state.notice,
      noticeToken: opponentInCheck ? state.noticeToken + 1 : state.noticeToken,
    );

    _startClock();

    if (state.mode == GameMode.vsAi) {
      _persistProgress(nextBoard, undosUsed: state.undosUsed);
      if (!isAiMove && !isRemote && nextBoard.turn == state.aiColor) {
        _triggerAiTurn();
      }
    }
  }

  /// Immediately asks the active AI worker to play the best move found so far.
  void forceAiMoveNow() {
    if (!state.isAiThinking || !state.canForceAiMove || state.isGameOver) {
      return;
    }
    _triggerHaptic(selection: true);
    _stopAiThinkTimers();
    state = state.copyWith(canForceAiMove: false);
    _activeAiSource?.forceMoveNow();
  }

  Future<void> _triggerAiTurn() async {
    if (state.mode != GameMode.vsAi ||
        state.isGameOver ||
        state.board.turn != state.aiColor) {
      return;
    }

    _stopAiThinkTimers();
    final generation = _sessionGeneration;
    final boardSnapshot = state.board;
    final aiColor = state.aiColor;
    final difficulty = state.difficulty;
    final forceDelay = state.forceAiMoveDelay;
    var longThinkDetected = false;

    final factory = ref.read(aiMoveSourceFactoryProvider);
    final source = factory(
      aiColor: aiColor,
      difficulty: difficulty,
      remainingClockSeconds: aiColor.isWhite
          ? state.whiteRemainingSeconds
          : state.blackRemainingSeconds,
    );
    _activeAiSource = source;

    state = state.copyWith(
      isAiThinking: true,
      canForceAiMove: false,
      isHintLoading: false,
      clearSelection: true,
      clearHintMove: true,
    );

    _longThinkMarkerTimer = Timer(const Duration(seconds: 5), () {
      if (generation == _sessionGeneration && state.isAiThinking) {
        longThinkDetected = true;
      }
    });

    _forceMoveOfferTimer = Timer(forceDelay, () {
      if (generation == _sessionGeneration &&
          state.isAiThinking &&
          !state.isGameOver) {
        longThinkDetected = true;
        state = state.copyWith(canForceAiMove: true);
      }
    });

    final move = await source.nextMove(boardSnapshot);
    _stopAiThinkTimers();

    if (generation != _sessionGeneration || move == null) {
      return;
    }
    _activeAiSource = null;

    final nextLongThinkCount =
        longThinkDetected ? state.aiLongThinkCount + 1 : state.aiLongThinkCount;

    if (state.isGameOver || state.board.turn != aiColor) {
      state = state.copyWith(
        isAiThinking: false,
        canForceAiMove: false,
        aiLongThinkCount: nextLongThinkCount,
      );
      return;
    }

    if (nextLongThinkCount != state.aiLongThinkCount || state.canForceAiMove) {
      state = state.copyWith(
        canForceAiMove: false,
        aiLongThinkCount: nextLongThinkCount,
      );
    }

    _applyAndAdvanceMove(move, isRemote: false, isAiMove: true);
  }

  void _startClock() {
    _stopClock();
    if (!state.rules.useTimeLimit || state.isGameOver || state.isReplaying) {
      return;
    }

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.isGameOver ||
          state.isReplaying ||
          !state.rules.useTimeLimit ||
          state.isOpponentDisconnected) {
        _stopClock();
        return;
      }

      final activeIsWhite = state.currentTurn.isWhite;
      final current = activeIsWhite
          ? (state.whiteRemainingSeconds ?? state.rules.initialTimeSeconds)
          : (state.blackRemainingSeconds ?? state.rules.initialTimeSeconds);
      final next = current - 1;

      if (next <= 0) {
        // In Nearby P2P, Host is authoritative for timeouts so both devices stay in sync.
        if (state.isNearbyP2p && !state.isHost) {
          state = activeIsWhite
              ? state.copyWith(whiteRemainingSeconds: 0)
              : state.copyWith(blackRemainingSeconds: 0);
          return;
        }
        final winner = state.currentTurn.opponent;
        if (state.isNearbyP2p && state.isHost) {
          _sendPacketBestEffort(TimeoutPacket(winner: winner));
        }
        _applyTimeout(winner);
      } else {
        if (next <= 10 &&
            (state.isLocalTwoPlayer || state.currentTurn == state.humanColor)) {
          _triggerHaptic(selection: true);
        }
        state = activeIsWhite
            ? state.copyWith(whiteRemainingSeconds: next)
            : state.copyWith(blackRemainingSeconds: next);
      }
    });
  }

  void _applyTimeout(ChessColor winner) {
    _stopClock();
    _cancelAllWorkers();
    _sessionGeneration++;

    final timeoutResult = GameResult.timeout(winner: winner);
    final loserIsWhite = winner.isBlack;

    state = state.copyWith(
      whiteRemainingSeconds: loserIsWhite ? 0 : state.whiteRemainingSeconds,
      blackRemainingSeconds: !loserIsWhite ? 0 : state.blackRemainingSeconds,
      result: timeoutResult,
      isAiThinking: false,
      isHintLoading: false,
      clearSelection: true,
      clearPendingPromotion: true,
      clearHintMove: true,
      hasIncomingUndoRequest: false,
      isWaitingUndoResponse: false,
      hasIncomingDrawOffer: false,
      isWaitingDrawResponse: false,
    );

    _onMatchFinished(timeoutResult.status);
  }

  void _stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void _playMoveAudioAndHaptic({
    required ChessMove move,
    required bool inCheck,
    required bool finished,
  }) {
    if (finished) return; // _onMatchFinished handles end sound & heavy haptic
    if (inCheck) {
      _triggerHaptic(heavy: true);
      _playSound((s) => s.playCheck());
    } else if (move.isPromotion) {
      _triggerHaptic();
      _playSound((s) => s.playPromote());
    } else if (move.isCastle) {
      _triggerHaptic();
      _playSound((s) => s.playCastle());
    } else if (move.isCapture) {
      _triggerHaptic();
      _playSound((s) => s.playCapture());
    } else {
      _triggerHaptic();
      _playSound((s) => s.playMove());
    }
  }

  void _onMatchFinished(GameStatus status) {
    _triggerHaptic(heavy: true);
    if (state.isLocalTwoPlayer) {
      if (status == GameStatus.draw) {
        _playSound((s) => s.playDraw());
      } else {
        _playSound((s) => s.playWin());
      }
      return;
    }

    if (status == GameStatus.draw) {
      _playSound((s) => s.playDraw());
    } else if (status.winner == state.humanColor) {
      _playSound((s) => s.playWin());
    } else {
      _playSound((s) => s.playLose());
    }

    if (state.mode == GameMode.vsAi) {
      ref.read(savedMatchProvider.notifier).clear();
      ref.read(statsProvider.notifier).recordResult(
            difficulty: state.difficulty,
            status: status,
            humanColor: state.humanColor,
          );
    }
  }

  void _persistProgress(ChessBoardState board, {required int undosUsed}) {
    if (board.isEmpty) return;
    ref.read(savedMatchProvider.notifier).save(
          SavedMatch(
            difficulty: state.difficulty,
            humanColor: state.humanColor,
            colorPreference: state.colorPreference,
            rules: state.rules,
            undosUsed: undosUsed,
            uciMoves: [for (final m in board.history) m.uci],
            whiteRemainingSeconds: state.whiteRemainingSeconds,
            blackRemainingSeconds: state.blackRemainingSeconds,
            updatedAtIso: DateTime.now().toIso8601String(),
          ),
        );
  }

  void _sendPacketBestEffort(MatchPacket packet) {
    final transport = _p2pTransport;
    if (transport == null ||
        transport.currentState != TransportConnectionState.connected) {
      return;
    }
    unawaited(transport.send(packet).catchError((_) {}));
  }

  void _detachP2pTransport({required bool closeTransport}) {
    _p2pPacketSub?.cancel();
    _p2pPacketSub = null;
    _p2pStateSub?.cancel();
    _p2pStateSub = null;
    final transport = _p2pTransport;
    _p2pTransport = null;
    if (closeTransport && transport != null) {
      unawaited(transport.close().catchError((_) {}));
    }
  }

  void _stopAiThinkTimers() {
    _forceMoveOfferTimer?.cancel();
    _forceMoveOfferTimer = null;
    _longThinkMarkerTimer?.cancel();
    _longThinkMarkerTimer = null;
  }

  void _cancelAllWorkers() {
    _stopAiThinkTimers();
    _activeAiSource?.cancel();
    _activeAiSource = null;
    _cancelHint();
  }

  void _cancelHint() {
    _activeHintSource?.cancel();
    _activeHintSource = null;
  }

  void _playSound(Future<void> Function(SoundService sound) play) {
    if (!ref.read(settingsProvider).soundEnabled) return;
    play(ref.read(soundServiceProvider));
  }

  void _triggerHaptic({bool selection = false, bool heavy = false}) {
    if (!ref.read(settingsProvider).hapticEnabled) return;
    if (heavy) {
      HapticFeedback.heavyImpact();
    } else if (selection) {
      HapticFeedback.selectionClick();
    } else {
      HapticFeedback.lightImpact();
    }
  }
}
