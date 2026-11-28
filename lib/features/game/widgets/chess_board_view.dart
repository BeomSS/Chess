import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart';
import '../../../shared/theme/app_theme.dart';
import 'chess_piece_painter.dart';

/// Interactive 8x8 Chessboard widget supporting:
/// - Tap-to-select & tap-to-move
/// - Drag-and-drop piece movement
/// - Smooth piece glide animation on move completion
/// - Last-move, check halo, legal-move dot/ring, and AI hint arrow overlays
/// - Board orientation flipping (White or Black at bottom)
class ChessBoardView extends StatefulWidget {
  const ChessBoardView({
    super.key,
    required this.board,
    required this.flipped,
    required this.interactive,
    required this.showCoordinates,
    required this.showLegalMoves,
    this.selectedSquare,
    this.legalTargets = const {},
    this.checkedKingSquare,
    this.hintMove,
    required this.onSquareTap,
    required this.onPieceDragStart,
    required this.onPieceDragDrop,
  });

  final ChessBoardState board;
  final bool flipped;
  final bool interactive;
  final bool showCoordinates;
  final bool showLegalMoves;
  final Square? selectedSquare;
  final Set<Square> legalTargets;
  final Square? checkedKingSquare;
  final ChessMove? hintMove;
  final ValueChanged<Square> onSquareTap;
  final ValueChanged<Square> onPieceDragStart;
  final void Function(Square from, Square to) onPieceDragDrop;

  @override
  State<ChessBoardView> createState() => _ChessBoardViewState();
}

class _ChessBoardViewState extends State<ChessBoardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveAnimController;
  ChessMove? _animatingMove;

  // Active drag state
  Square? _draggingFrom;
  ChessPiece? _draggingPiece;
  Offset? _dragPosition;
  Square? _dragHoverSquare;

  @override
  void initState() {
    super.initState();
    _moveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _animatingMove = null);
        }
      });
  }

  @override
  void didUpdateWidget(covariant ChessBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final prevLast = oldWidget.board.lastMove;
    final nextLast = widget.board.lastMove;
    if (nextLast != null &&
        nextLast != prevLast &&
        widget.board.moveCount == oldWidget.board.moveCount + 1) {
      _animatingMove = nextLast;
      _moveAnimController.forward(from: 0);
    } else if (widget.board.moveCount != oldWidget.board.moveCount) {
      _animatingMove = null;
      _moveAnimController.stop();
    }
  }

  @override
  void dispose() {
    _moveAnimController.dispose();
    super.dispose();
  }

  Square? _offsetToSquare(Offset localOffset, double boardSize) {
    final sqSize = boardSize / 8;
    final colVis = (localOffset.dx / sqSize).floor();
    final rowVis = (localOffset.dy / sqSize).floor();
    if (rowVis < 0 || rowVis > 7 || colVis < 0 || colVis > 7) return null;
    final row = widget.flipped ? 7 - rowVis : rowVis;
    final col = widget.flipped ? 7 - colVis : colVis;
    return Square(row, col);
  }

  Offset _squareTopLeft(Square sq, double sqSize) {
    final visRow = widget.flipped ? 7 - sq.row : sq.row;
    final visCol = widget.flipped ? 7 - sq.col : sq.col;
    return Offset(visCol * sqSize, visRow * sqSize);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.paletteOf(context);
    const framePadding = 6.0;

    return Container(
      padding: const EdgeInsets.all(framePadding),
      decoration: BoxDecoration(
        color: palette.boardFrame,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.boardFrameTrim, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.45 : 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final boardSize =
                math.min(constraints.maxWidth, constraints.maxHeight);
            final sqSize = boardSize / 8;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.interactive
                  ? (details) {
                      final sq =
                          _offsetToSquare(details.localPosition, boardSize);
                      if (sq != null) {
                        widget.onSquareTap(sq);
                      }
                    }
                  : null,
              onPanStart: widget.interactive
                  ? (details) {
                      final sq =
                          _offsetToSquare(details.localPosition, boardSize);
                      if (sq == null) return;
                      final piece = widget.board.pieceAt(sq);
                      if (piece == null || piece.color != widget.board.turn) {
                        return;
                      }
                      widget.onPieceDragStart(sq);
                      setState(() {
                        _draggingFrom = sq;
                        _draggingPiece = piece;
                        _dragPosition = details.localPosition;
                        _dragHoverSquare = sq;
                      });
                    }
                  : null,
              onPanUpdate: widget.interactive
                  ? (details) {
                      if (_draggingFrom == null) return;
                      setState(() {
                        _dragPosition = details.localPosition;
                        _dragHoverSquare =
                            _offsetToSquare(details.localPosition, boardSize);
                      });
                    }
                  : null,
              onPanEnd: widget.interactive
                  ? (_) {
                      final from = _draggingFrom;
                      final to = _dragHoverSquare;
                      setState(() {
                        _draggingFrom = null;
                        _draggingPiece = null;
                        _dragPosition = null;
                        _dragHoverSquare = null;
                      });
                      if (from != null && to != null && from != to) {
                        widget.onPieceDragDrop(from, to);
                      }
                    }
                  : null,
              onPanCancel: () {
                if (_draggingFrom != null) {
                  setState(() {
                    _draggingFrom = null;
                    _draggingPiece = null;
                    _dragPosition = null;
                    _dragHoverSquare = null;
                  });
                }
              },
              child: SizedBox.square(
                dimension: boardSize,
                child: AnimatedBuilder(
                  animation: _moveAnimController,
                  builder: (context, _) {
                    final animT = Curves.easeOutCubic
                        .transform(_moveAnimController.value);
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Base squares, highlights, coordinates, static pieces, hint arrow
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _ChessBoardPainter(
                              board: widget.board,
                              palette: palette,
                              flipped: widget.flipped,
                              showCoordinates: widget.showCoordinates,
                              showLegalMoves: widget.showLegalMoves,
                              selectedSquare: widget.selectedSquare,
                              legalTargets: widget.legalTargets,
                              checkedKingSquare: widget.checkedKingSquare,
                              hintMove: widget.hintMove,
                              hiddenSquares: {
                                ?_draggingFrom,
                                ?_animatingMove?.to,
                              },
                              dragHoverSquare: _dragHoverSquare,
                              coordinateFontFamily:
                                  DefaultTextStyle.of(context).style.fontFamily,
                            ),
                          ),
                        ),
                        // Smooth animated moving piece
                        if (_animatingMove != null)
                          _buildAnimatedPiece(_animatingMove!, sqSize, animT),
                        // Floating dragged piece slightly elevated above touch point
                        if (_draggingPiece != null && _dragPosition != null)
                          Positioned(
                            left: _dragPosition!.dx - sqSize * 0.62,
                            top: _dragPosition!.dy - sqSize * 0.82,
                            child: IgnorePointer(
                              child: ChessPieceWidget(
                                piece: _draggingPiece!,
                                size: sqSize * 1.24,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAnimatedPiece(ChessMove move, double sqSize, double t) {
    final start = _squareTopLeft(move.from, sqSize);
    final end = _squareTopLeft(move.to, sqSize);
    final current = Offset.lerp(start, end, t)!;
    final piece = move.promotion != null
        ? ChessPiece(move.movedPiece.color, move.promotion!)
        : move.movedPiece;

    return Positioned(
      left: current.dx,
      top: current.dy,
      child: IgnorePointer(
        child: ChessPieceWidget(
          piece: piece,
          size: sqSize,
        ),
      ),
    );
  }
}

class _ChessBoardPainter extends CustomPainter {
  const _ChessBoardPainter({
    required this.board,
    required this.palette,
    required this.flipped,
    required this.showCoordinates,
    required this.showLegalMoves,
    required this.selectedSquare,
    required this.legalTargets,
    required this.checkedKingSquare,
    required this.hintMove,
    required this.hiddenSquares,
    required this.dragHoverSquare,
    this.coordinateFontFamily,
  });

  final ChessBoardState board;
  final ChessPalette palette;
  final bool flipped;
  final bool showCoordinates;
  final bool showLegalMoves;
  final Square? selectedSquare;
  final Set<Square> legalTargets;
  final Square? checkedKingSquare;
  final ChessMove? hintMove;
  final Set<Square> hiddenSquares;
  final Square? dragHoverSquare;
  final String? coordinateFontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final sqSize = size.width / 8;
    final lastMove = board.lastMove;

    // 1. Draw 64 alternating Modern Slate & Cream squares
    for (var visRow = 0; visRow < 8; visRow++) {
      for (var visCol = 0; visCol < 8; visCol++) {
        final row = flipped ? 7 - visRow : visRow;
        final col = flipped ? 7 - visCol : visCol;
        final sq = Square(row, col);
        final rect = Rect.fromLTWH(visCol * sqSize, visRow * sqSize, sqSize, sqSize);

        final baseColor =
            sq.isLight ? palette.boardLightSquare : palette.boardDarkSquare;
        canvas.drawRect(rect, Paint()..color = baseColor);

        // Last move subtle tint
        if (lastMove != null && (sq == lastMove.from || sq == lastMove.to)) {
          canvas.drawRect(rect, Paint()..color = palette.lastMoveSquare);
        }

        // Hint move square highlight
        if (hintMove != null && (sq == hintMove!.from || sq == hintMove!.to)) {
          canvas.drawRect(rect, Paint()..color = palette.hintSquare);
        }

        // Selected square highlight
        if (selectedSquare == sq) {
          canvas.drawRect(rect, Paint()..color = palette.selectedSquare);
        }

        // Drag hover target highlight
        if (dragHoverSquare == sq && legalTargets.contains(sq)) {
          canvas.drawRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = palette.accentGold,
          );
        }

        // King in check radial crimson halo
        if (checkedKingSquare == sq) {
          final halo = Paint()
            ..shader = RadialGradient(
              colors: [
                palette.checkHalo.withValues(alpha: 0.85),
                palette.checkHalo.withValues(alpha: 0.48),
                palette.checkHalo.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.56, 1.0],
            ).createShader(rect);
          canvas.drawRect(rect, halo);
        }
      }
    }

    // 2. Coordinates along left edge (ranks) and bottom edge (files)
    if (showCoordinates) {
      _paintCoordinates(canvas, sqSize);
    }

    // 3. Legal move indicators (empty dots drawn before pieces, capture rings on top)
    if (showLegalMoves && legalTargets.isNotEmpty) {
      for (final target in legalTargets) {
        final piece = board.pieceAt(target);
        if (piece == null) {
          final visRow = flipped ? 7 - target.row : target.row;
          final visCol = flipped ? 7 - target.col : target.col;
          final center = Offset(
            (visCol + 0.5) * sqSize,
            (visRow + 0.5) * sqSize,
          );
          canvas.drawCircle(
            center,
            sqSize * 0.165,
            Paint()..color = palette.legalMoveDot,
          );
        }
      }
    }

    // 4. Polished 3D pieces
    for (var i = 0; i < 64; i++) {
      final piece = board.pieceAtIndex(i);
      if (piece == null) continue;
      final sq = Square.fromIndex(i);
      if (hiddenSquares.contains(sq)) continue;

      final visRow = flipped ? 7 - sq.row : sq.row;
      final visCol = flipped ? 7 - sq.col : sq.col;

      canvas.save();
      canvas.translate(visCol * sqSize, visRow * sqSize);
      ChessPiecePainter.paintPiece(canvas, sqSize, piece);
      canvas.restore();
    }

    // 5. Capture rings on legal target squares occupied by opponent
    if (showLegalMoves && legalTargets.isNotEmpty) {
      for (final target in legalTargets) {
        final piece = board.pieceAt(target);
        if (piece != null) {
          final visRow = flipped ? 7 - target.row : target.row;
          final visCol = flipped ? 7 - target.col : target.col;
          final center = Offset(
            (visCol + 0.5) * sqSize,
            (visRow + 0.5) * sqSize,
          );
          canvas.drawCircle(
            center,
            sqSize * 0.43,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = sqSize * 0.085
              ..color = palette.legalMoveDot,
          );
        }
      }
    }

    // 6. Hint directional arrow
    if (hintMove != null) {
      _paintHintArrow(canvas, sqSize, hintMove!);
    }
  }

  void _paintCoordinates(Canvas canvas, double sqSize) {
    final fontSize = (sqSize * 0.21).clamp(8.5, 13.0);
    for (var i = 0; i < 8; i++) {
      // Rank numbers on leftmost column (visCol == 0)
      final row = flipped ? 7 - i : i;
      final rankSquare = Square(row, flipped ? 7 : 0);
      final rankColor = rankSquare.isLight
          ? palette.boardDarkSquare
          : palette.boardLightSquare;
      final rankPainter = TextPainter(
        text: TextSpan(
          text: '${8 - row}',
          style: TextStyle(
            fontFamily: coordinateFontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: rankColor.withValues(alpha: 0.92),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      rankPainter.paint(
        canvas,
        Offset(sqSize * 0.08, i * sqSize + sqSize * 0.06),
      );

      // File letters on bottommost row (visRow == 7)
      final col = flipped ? 7 - i : i;
      final fileSquare = Square(flipped ? 0 : 7, col);
      final fileColor = fileSquare.isLight
          ? palette.boardDarkSquare
          : palette.boardLightSquare;
      final filePainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(97 + col),
          style: TextStyle(
            fontFamily: coordinateFontFamily,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: fileColor.withValues(alpha: 0.92),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      filePainter.paint(
        canvas,
        Offset(
          (i + 1) * sqSize - filePainter.width - sqSize * 0.08,
          8 * sqSize - filePainter.height - sqSize * 0.05,
        ),
      );
    }
  }

  void _paintHintArrow(Canvas canvas, double sqSize, ChessMove move) {
    final fromVisRow = flipped ? 7 - move.from.row : move.from.row;
    final fromVisCol = flipped ? 7 - move.from.col : move.from.col;
    final toVisRow = flipped ? 7 - move.to.row : move.to.row;
    final toVisCol = flipped ? 7 - move.to.col : move.to.col;

    final start = Offset((fromVisCol + 0.5) * sqSize, (fromVisRow + 0.5) * sqSize);
    final end = Offset((toVisCol + 0.5) * sqSize, (toVisRow + 0.5) * sqSize);
    final vec = end - start;
    final len = vec.distance;
    if (len < 1) return;

    final dir = vec / len;
    final headLen = sqSize * 0.34;
    final shaftEnd = end - dir * (headLen * 0.72);
    final arrowColor = palette.accentSlate.withValues(alpha: 0.85);

    canvas.drawLine(
      start + dir * (sqSize * 0.14),
      shaftEnd,
      Paint()
        ..color = arrowColor
        ..strokeWidth = sqSize * 0.14
        ..strokeCap = StrokeCap.round,
    );

    final perp = Offset(-dir.dy, dir.dx);
    final head = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - dir.dx * headLen + perp.dx * (headLen * 0.62),
        end.dy - dir.dy * headLen + perp.dy * (headLen * 0.62),
      )
      ..lineTo(
        end.dx - dir.dx * headLen - perp.dx * (headLen * 0.62),
        end.dy - dir.dy * headLen - perp.dy * (headLen * 0.62),
      )
      ..close();
    canvas.drawPath(head, Paint()..color = arrowColor);
  }

  @override
  bool shouldRepaint(covariant _ChessBoardPainter oldDelegate) =>
      oldDelegate.board != board ||
      oldDelegate.palette != palette ||
      oldDelegate.flipped != flipped ||
      oldDelegate.showCoordinates != showCoordinates ||
      oldDelegate.showLegalMoves != showLegalMoves ||
      oldDelegate.selectedSquare != selectedSquare ||
      oldDelegate.legalTargets != legalTargets ||
      oldDelegate.checkedKingSquare != checkedKingSquare ||
      oldDelegate.hintMove != hintMove ||
      oldDelegate.dragHoverSquare != dragHoverSquare ||
      oldDelegate.hiddenSquares.length != hiddenSquares.length;
}
