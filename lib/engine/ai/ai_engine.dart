import '../model/chess_board_state.dart';
import '../model/chess_color.dart';
import '../model/chess_move.dart';
import 'ai_difficulty.dart';

/// Synchronous Chess AI engine contract (invoked inside a background Isolate).
abstract class ChessAiEngine {
  ChessMove? findBestMoveSync({
    required ChessBoardState board,
    required ChessColor aiColor,
    required AiDifficulty difficulty,
    int? maxThinkMsOverride,
  });
}
