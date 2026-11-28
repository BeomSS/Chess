import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../l10n/app_strings.dart';
import '../../shared/layout/responsive_layout.dart';
import '../../shared/providers/app_providers.dart';
import '../../shared/theme/app_theme.dart';
import '../settings/settings_sheet.dart';
import 'controller/game_controller.dart';
import 'controller/game_state.dart';
import 'widgets/chess_board_view.dart';
import 'widgets/game_hud.dart';
import 'widgets/promotion_dialog.dart';

/// Main interactive Chess match screen supporting AI, Local 2P, and Nearby P2P.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  GameNotice? _bannerNotice;
  Timer? _noticeTimer;
  bool _promotionDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initialNotice = ref.read(gameControllerProvider).notice;
      if (initialNotice != null) {
        _showNotice(initialNotice);
      }
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _showNotice(GameNotice notice) {
    _noticeTimer?.cancel();
    setState(() => _bannerNotice = notice);
    _noticeTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() => _bannerNotice = null);
      }
    });
  }

  Future<void> _openPromotionPicker(PendingPromotion pending) async {
    if (_promotionDialogOpen || !mounted) return;
    _promotionDialogOpen = true;
    final choice = await PromotionDialog.show(context, pending.color);
    _promotionDialogOpen = false;
    if (mounted) {
      ref.read(gameControllerProvider.notifier).completePromotion(choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final state = ref.watch(gameControllerProvider);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(gameControllerProvider.notifier);

    ref.listen<int>(
      gameControllerProvider.select((st) => st.noticeToken),
      (prev, next) {
        final notice = ref.read(gameControllerProvider).notice;
        if (notice != null) {
          _showNotice(notice);
        }
      },
    );

    ref.listen<PendingPromotion?>(
      gameControllerProvider.select((st) => st.pendingPromotion),
      (prev, next) {
        if (next != null && prev == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _openPromotionPicker(next);
          });
        }
      },
    );

    final noticeText =
        _bannerNotice != null ? s.formatGameNotice(_bannerNotice!) : null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          controller.pauseAndLeave();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.gameAppBarTitle(state),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          actions: [
            IconButton(
              tooltip: s.flipBoardTooltip,
              icon: const Icon(Icons.swap_vert_rounded),
              onPressed: controller.toggleFlipBoard,
            ),
            IconButton(
              tooltip: s.settingsTooltip,
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => SettingsSheet.show(context),
            ),
          ],
        ),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final isTablet = ResponsiveLayout.isTablet(context);
              final isSideBySide =
                  ResponsiveLayout.useSideBySideLayout(context);

              final consentBanner = state.hasIncomingUndoRequest
                  ? _P2pConsentBanner(
                      icon: Icons.undo_rounded,
                      message: s.p2pUndoRequestBanner(state.opponentName),
                      onDecline: () => controller.respondToUndoRequest(false),
                      onAccept: () => controller.respondToUndoRequest(true),
                    )
                  : state.hasIncomingDrawOffer
                      ? _P2pConsentBanner(
                          icon: Icons.handshake_outlined,
                          message: s.p2pDrawOfferBanner(state.opponentName),
                          onDecline: () => controller.respondToDrawOffer(false),
                          onAccept: () => controller.respondToDrawOffer(true),
                        )
                      : state.hasIncomingRematchRequest
                          ? _P2pConsentBanner(
                              icon: Icons.replay_rounded,
                              message: s.p2pRematchRequestBanner(
                                state.opponentName,
                              ),
                              onDecline: () =>
                                  controller.respondToRematchRequest(false),
                              onAccept: () =>
                                  controller.respondToRematchRequest(true),
                            )
                          : null;

              final forceMoveBanner =
                  state.isAiThinking && state.canForceAiMove && !state.isGameOver
                      ? _ForceAiMoveBanner(
                          onForceMove: controller.forceAiMoveNow,
                        )
                      : null;

              final activeTopBanner = consentBanner ?? forceMoveBanner;

              final bottomControls = state.isReplaying
                  ? ReplayControlBar(
                      currentStep: state.replayMoveCount ?? 0,
                      totalMoves: state.board.moveCount,
                      onSeek: controller.setReplayStep,
                      onStepDelta: controller.stepReplay,
                      onExitReplay: controller.exitReplay,
                    )
                  : state.isGameOver
                      ? _GameResultBanner(
                          state: state,
                          onReplay: controller.enterReplay,
                          onRematch: controller.restart,
                          onHome: () => Navigator.of(context).pop(),
                        )
                      : (state.isNearbyP2p && state.isOpponentDisconnected)
                          ? _DisconnectedBanner(
                              onHome: () => Navigator.of(context).pop(),
                            )
                          : GameActionBar(
                              state: state,
                              onUndo: controller.undo,
                              onHint: controller.requestHint,
                              onOfferDraw: controller.offerP2pDraw,
                              onResign: () =>
                                  _confirmResign(context, controller),
                              onRestart: () =>
                                  _confirmRestart(context, controller),
                            );

              Widget buildBoardStage() {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final extent = ResponsiveLayout.computeBoardExtent(
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                      isTablet: isTablet,
                      isSideBySide: isSideBySide,
                    );
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.square(
                          dimension: extent,
                          child: ChessBoardView(
                            board: state.displayBoard,
                            flipped: state.boardFlipped,
                            interactive: state.isHumanTurn,
                            showCoordinates: settings.showCoordinates,
                            showLegalMoves: settings.showLegalMoves,
                            selectedSquare:
                                state.isReplaying ? null : state.selectedSquare,
                            legalTargets: state.isReplaying
                                ? const {}
                                : state.legalTargetSquares,
                            checkedKingSquare: state.checkedKingSquare,
                            hintMove:
                                state.isReplaying ? null : state.hintMove,
                            onSquareTap: controller.onSquareTapped,
                            onPieceDragStart: controller.onPieceDragStart,
                            onPieceDragDrop: controller.onPieceDragDrop,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity:
                                  noticeText != null && noticeText.isNotEmpty
                                      ? 1.0
                                      : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: noticeText == null || noticeText.isEmpty
                                  ? const SizedBox.shrink()
                                  : Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.boardFrame.withValues(
                                          alpha: 0.94,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: p.accentGold
                                              .withValues(alpha: 0.45),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.25),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        noticeText,
                                        style: const TextStyle(
                                          color: Color(0xFFF6F3EC),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              }

              // Tablet landscape: 2-column side-by-side layout.
              if (isSideBySide) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Row(
                        children: [
                          Expanded(child: buildBoardStage()),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: 340,
                            child: LayoutBuilder(
                              builder: (context, sideConstraints) {
                                return SingleChildScrollView(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: sideConstraints.maxHeight,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            GameStatusHeader(
                                              state: state,
                                              vertical: true,
                                            ),
                                            if (state.board.isNotEmpty) ...[
                                              const SizedBox(height: 10),
                                              MoveHistoryStrip(
                                                history: state.board.history,
                                                activeStep:
                                                    state.replayMoveCount,
                                              ),
                                            ],
                                            if (activeTopBanner != null) ...[
                                              const SizedBox(height: 12),
                                              activeTopBanner,
                                            ],
                                          ],
                                        ),
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 16),
                                          child: bottomControls,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // Phone portrait & Tablet portrait: centered vertical stack.
              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isTablet ? 600 : double.infinity,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isTablet ? 24 : 14,
                      4,
                      isTablet ? 24 : 14,
                      isTablet ? 22 : 14,
                    ),
                    child: Column(
                      children: [
                        GameStatusHeader(state: state),
                        if (state.board.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          MoveHistoryStrip(
                            history: state.board.history,
                            activeStep: state.replayMoveCount,
                          ),
                        ],
                        if (activeTopBanner != null) ...[
                          const SizedBox(height: 8),
                          activeTopBanner,
                        ],
                        const SizedBox(height: 10),
                        Expanded(child: buildBoardStage()),
                        const SizedBox(height: 12),
                        bottomControls,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRestart(
    BuildContext context,
    GameController controller,
  ) async {
    if (ref.read(gameControllerProvider).board.isEmpty) {
      controller.restart();
      return;
    }
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.restartDialogTitle),
        content: Text(s.restartDialogContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.restartAction),
          ),
        ],
      ),
    );
    if (ok == true) {
      controller.restart();
    }
  }

  Future<void> _confirmResign(
    BuildContext context,
    GameController controller,
  ) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.resignDialogTitle),
        content: Text(s.resignDialogContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.resignButton),
          ),
        ],
      ),
    );
    if (ok == true) {
      controller.resign();
    }
  }
}

class _ForceAiMoveBanner extends StatelessWidget {
  const _ForceAiMoveBanner({required this.onForceMove});

  final VoidCallback onForceMove;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.accentGold, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, color: p.accentGold, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              s.aiLongThinkBanner,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.inkPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: onForceMove,
            icon: const Icon(Icons.fast_forward_rounded, size: 16),
            label: Text(s.forceMoveNowButton),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              textStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _P2pConsentBanner extends StatelessWidget {
  const _P2pConsentBanner({
    required this.icon,
    required this.message,
    required this.onDecline,
    required this.onAccept,
  });

  final IconData icon;
  final String message;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.accentGold, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: p.accentGold, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.inkPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: onDecline,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: Text(s.decline),
          ),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: onAccept,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(s.accept),
          ),
        ],
      ),
    );
  }
}

class _DisconnectedBanner extends StatelessWidget {
  const _DisconnectedBanner({required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.dangerCrimson.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: p.dangerCrimson, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.disconnectedBannerText,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: p.inkPrimary,
              ),
            ),
          ),
          FilledButton(onPressed: onHome, child: Text(s.leave)),
        ],
      ),
    );
  }
}

class _GameResultBanner extends StatelessWidget {
  const _GameResultBanner({
    required this.state,
    required this.onReplay,
    required this.onRematch,
    required this.onHome,
  });

  final GameState state;
  final VoidCallback onReplay;
  final VoidCallback onRematch;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final status = state.result.status;
    final isDraw = status == GameStatus.draw;
    final iWon = !isDraw &&
        (state.isLocalTwoPlayer || status.winner == state.humanColor);

    final Color accent;
    final IconData icon;
    if (isDraw) {
      accent = p.accentGold;
      icon = Icons.handshake_rounded;
    } else if (iWon) {
      accent = p.winEmerald;
      icon = state.result.isTimeout
          ? Icons.timer_off_rounded
          : Icons.emoji_events_rounded;
    } else {
      accent = p.dangerCrimson;
      icon = state.result.isTimeout
          ? Icons.timer_off_rounded
          : Icons.psychology_rounded;
    }

    final rematchDisabled = state.isNearbyP2p &&
        (state.isOpponentDisconnected || state.isWaitingRematchResponse);
    final rematchLabel = state.isNearbyP2p && state.isWaitingRematchResponse
        ? s.waitingRematchLabel
        : s.rematchButton;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.resultHeadline(state),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    Text(
                      s.resultDetail(state),
                      style: TextStyle(fontSize: 13, color: p.inkSecondary),
                    ),
                  ],
                ),
              ),
              if (state.board.isNotEmpty)
                TextButton.icon(
                  onPressed: onReplay,
                  icon: const Icon(Icons.history_edu_rounded, size: 18),
                  label: Text(s.replayButton),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onHome,
                  child: Text(s.home),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: rematchDisabled ? null : onRematch,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: Text(rematchLabel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
