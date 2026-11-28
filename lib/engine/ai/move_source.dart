import '../model/chess_board_state.dart';
import '../model/chess_move.dart';

/// Asynchronous, cancellable source of moves (Isolate AI, Hint, etc.).
abstract class MoveSource {
  Future<ChessMove?> nextMove(ChessBoardState board);

  /// Requests the source to immediately finish and return the best move found
  /// so far (used by the "바로 두기 / Move Now" UI button).
  void forceMoveNow() {}

  void cancel();
}
