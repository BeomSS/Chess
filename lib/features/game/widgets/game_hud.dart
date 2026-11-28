import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart';
import '../../../l10n/app_strings.dart';
import '../../../shared/theme/app_theme.dart';
import '../controller/game_state.dart';
import 'chess_piece_painter.dart';

/// Top or side player status panel showing White/Black roles, active turn,
/// AI thinking indicator, live Chess clocks, captured pieces & material advantage.
class GameStatusHeader extends StatelessWidget {
  const GameStatusHeader({
    super.key,
    required this.state,
    this.vertical = false,
  });

  final GameState state;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final shownBoard = state.displayBoard;

    final whiteActive = !state.isGameOver &&
        !state.isReplaying &&
        state.currentTurn == ChessColor.white;
    final blackActive = !state.isGameOver &&
        !state.isReplaying &&
        state.currentTurn == ChessColor.black;

    final showClock = state.rules.useTimeLimit && !state.isReplaying;

    final whiteCard = _PlayerCard(
      color: ChessColor.white,
      title: s.playerTitle(state, ChessColor.white),
      subtitle: s.playerSubtitle(state, ChessColor.white, isActive: whiteActive),
      isActive: whiteActive,
      isThinking: !state.isLocalTwoPlayer &&
          state.humanColor != ChessColor.white &&
          (state.isAiThinking ||
              (state.isNearbyP2p &&
                  whiteActive &&
                  !state.isOpponentDisconnected)),
      remainingSeconds: showClock ? state.whiteRemainingSeconds : null,
      capturedPieces: shownBoard.capturedPiecesBy(ChessColor.white),
      materialLead: shownBoard.materialAdvantage(ChessColor.white),
    );

    final blackCard = _PlayerCard(
      color: ChessColor.black,
      title: s.playerTitle(state, ChessColor.black),
      subtitle: s.playerSubtitle(state, ChessColor.black, isActive: blackActive),
      isActive: blackActive,
      isThinking: !state.isLocalTwoPlayer &&
          state.humanColor != ChessColor.black &&
          (state.isAiThinking ||
              (state.isNearbyP2p &&
                  blackActive &&
                  !state.isOpponentDisconnected)),
      remainingSeconds: showClock ? state.blackRemainingSeconds : null,
      capturedPieces: shownBoard.capturedPiecesBy(ChessColor.black),
      materialLead: shownBoard.materialAdvantage(ChessColor.black),
    );

    final centerTop = state.isReplaying
        ? '${shownBoard.moveCount}/${state.board.moveCount}'
        : s.moveCountLabel(shownBoard.moveCount);
    final centerBottom = state.isReplaying
        ? s.replayLabel
        : (state.rules.useTimeLimit
            ? state.rules.timeControlCode
            : s.standardFidePill);

    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  centerBottom,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: p.accentSlate,
                  ),
                ),
                Text(
                  centerTop,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: p.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          state.boardFlipped ? whiteCard : blackCard,
          const SizedBox(height: 8),
          state.boardFlipped ? blackCard : whiteCard,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: whiteCard),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerTop,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: p.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                centerBottom,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: p.accentSlate,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: blackCard),
      ],
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.color,
    required this.title,
    required this.subtitle,
    required this.isActive,
    required this.isThinking,
    required this.capturedPieces,
    required this.materialLead,
    this.remainingSeconds,
  });

  final ChessColor color;
  final String title;
  final String subtitle;
  final bool isActive;
  final bool isThinking;
  final List<PieceType> capturedPieces;
  final int materialLead;
  final int? remainingSeconds;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);
    final isUrgent = remainingSeconds != null && remainingSeconds! <= 20;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? p.card : p.card.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUrgent && isActive
              ? p.dangerCrimson
              : (isActive ? p.accentGold : p.cardBorder),
          width: isActive ? 1.8 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: p.subtleSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: ChessPieceWidget(
                    piece: ChessPiece(color, PieceType.king),
                    size: 24,
                    showShadow: false,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: p.inkPrimary,
                            ),
                          ),
                        ),
                        if (remainingSeconds != null) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isUrgent && isActive
                                  ? p.dangerCrimson
                                  : (isActive ? p.accentSlate : p.subtleSurface),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              s.formatClock(remainingSeconds!),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: (isUrgent && isActive) || isActive
                                    ? Colors.white
                                    : p.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (isThinking) ...[
                          SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: p.accentGold,
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Expanded(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isThinking ? p.accentGold : p.inkSecondary,
                              fontWeight: isThinking
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (capturedPieces.isNotEmpty || materialLead > 0) ...[
            const SizedBox(height: 5),
            SizedBox(
              height: 16,
              child: Row(
                children: [
                  Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final type in capturedPieces.take(10))
                          Padding(
                            padding: const EdgeInsets.only(right: 1),
                            child: ChessPieceWidget(
                              piece: ChessPiece(color.opponent, type),
                              size: 15,
                              showShadow: false,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (materialLead > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        '+$materialLead',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: p.accentGold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact horizontal SAN move history strip (e.g. `1. e4 e5  2. Nf3 Nc6`).
class MoveHistoryStrip extends StatelessWidget {
  const MoveHistoryStrip({
    super.key,
    required this.history,
    this.activeStep,
  });

  final List<ChessMove> history;
  final int? activeStep;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    if (history.isEmpty) return const SizedBox.shrink();

    final highlightedIdx =
        activeStep != null ? activeStep! - 1 : history.length - 1;

    return Container(
      height: 30,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.cardBorder),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        reverse: true,
        itemCount: history.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, revIdx) {
          final idx = history.length - 1 - revIdx;
          final move = history[idx];
          final isWhiteMove = idx.isEven;
          final moveNum = (idx ~/ 2) + 1;
          final isCurrent = idx == highlightedIdx;

          return Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isCurrent
                    ? p.accentGold.withValues(alpha: 0.22)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isWhiteMove
                    ? '$moveNum. ${move.displayNotation}'
                    : move.displayNotation,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                  color: isCurrent ? p.inkPrimary : p.inkSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bottom action controls (Undo, Hint / Draw Offer, Resign, Restart).
class GameActionBar extends StatelessWidget {
  const GameActionBar({
    super.key,
    required this.state,
    required this.onUndo,
    required this.onHint,
    required this.onOfferDraw,
    required this.onResign,
    required this.onRestart,
  });

  final GameState state;
  final VoidCallback onUndo;
  final VoidCallback onHint;
  final VoidCallback onOfferDraw;
  final VoidCallback onResign;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: state.canUndo ? onUndo : null,
            icon: const Icon(Icons.undo_rounded, size: 17),
            label: Text(
              s.undoActionLabel(state),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: _compactStyle(p),
          ),
        ),
        if (!state.isLocalTwoPlayer && !state.isNearbyP2p) ...[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed:
                  (state.isHumanTurn && !state.isHintLoading) ? onHint : null,
              icon: state.isHintLoading
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: p.accentGold,
                      ),
                    )
                  : const Icon(Icons.lightbulb_outline_rounded, size: 17),
              label: Text(
                s.hintButton,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: _compactStyle(p),
            ),
          ),
        ],
        if (state.isNearbyP2p) ...[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: (!state.isOpponentDisconnected &&
                      !state.isWaitingDrawResponse)
                  ? onOfferDraw
                  : null,
              icon: const Icon(Icons.handshake_outlined, size: 17),
              label: Text(
                s.drawOfferButton,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: _compactStyle(p),
            ),
          ),
        ],
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: state.board.isNotEmpty ? onResign : onRestart,
            icon: Icon(
              state.board.isNotEmpty
                  ? Icons.flag_outlined
                  : Icons.refresh_rounded,
              size: 17,
            ),
            label: Text(
              state.board.isNotEmpty ? s.resignButton : s.newGameButton,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: _compactStyle(p),
          ),
        ),
        if (!state.isNearbyP2p && state.board.isNotEmpty) ...[
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: s.newGameButton,
            onPressed: onRestart,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            style: OutlinedButton.styleFrom(
              foregroundColor: p.inkPrimary,
              side: BorderSide(color: p.accentSlate.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ],
    );
  }

  ButtonStyle _compactStyle(ChessPalette p) => OutlinedButton.styleFrom(
        foregroundColor: p.inkPrimary,
        side: BorderSide(color: p.accentSlate.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      );
}

/// Interactive post-game replay scrubber bar (`|<`, `<`, Slider, `>`, `>|`, Exit).
class ReplayControlBar extends StatelessWidget {
  const ReplayControlBar({
    super.key,
    required this.currentStep,
    required this.totalMoves,
    required this.onSeek,
    required this.onStepDelta,
    required this.onExitReplay,
  });

  final int currentStep;
  final int totalMoves;
  final ValueChanged<int> onSeek;
  final ValueChanged<int> onStepDelta;
  final VoidCallback onExitReplay;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.history_edu_rounded, size: 18, color: p.accentGold),
              const SizedBox(width: 6),
              Text(
                s.replayProgressLabel(currentStep, totalMoves),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: p.inkPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onExitReplay,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(s.exitReplay),
              ),
            ],
          ),
          Slider(
            value: currentStep.toDouble(),
            min: 0,
            max: totalMoves.toDouble().clamp(1, 500),
            divisions: totalMoves > 0 ? totalMoves : 1,
            activeColor: p.accentGold,
            onChanged: (v) => onSeek(v.round()),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: s.replayFirstTooltip,
                onPressed: currentStep > 0 ? () => onSeek(0) : null,
                icon: const Icon(Icons.first_page_rounded),
              ),
              IconButton(
                tooltip: s.replayPrevTooltip,
                onPressed: currentStep > 0 ? () => onStepDelta(-1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: s.replayNextTooltip,
                onPressed:
                    currentStep < totalMoves ? () => onStepDelta(1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              IconButton(
                tooltip: s.replayLastTooltip,
                onPressed:
                    currentStep < totalMoves ? () => onSeek(totalMoves) : null,
                icon: const Icon(Icons.last_page_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
