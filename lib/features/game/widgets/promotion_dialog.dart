import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart';
import '../../../l10n/app_strings.dart';
import '../../../shared/theme/app_theme.dart';
import 'chess_piece_painter.dart';

/// Modal picker allowing a player to choose Queen, Rook, Bishop, or Knight
/// when a pawn reaches the promotion rank.
class PromotionDialog extends StatelessWidget {
  const PromotionDialog({
    super.key,
    required this.color,
  });

  final ChessColor color;

  static Future<PieceType?> show(BuildContext context, ChessColor color) {
    return showDialog<PieceType>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PromotionDialog(color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final p = AppTheme.paletteOf(context);

    return AlertDialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.cardBorder),
      ),
      title: Text(
        s.promotionDialogTitle,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: p.inkPrimary,
        ),
      ),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: PieceType.promotionChoices.map((type) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => Navigator.of(context).pop(type),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: p.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.cardBorder),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ChessPieceWidget(
                        piece: ChessPiece(color, type),
                        size: 52,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.pieceName(type),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
