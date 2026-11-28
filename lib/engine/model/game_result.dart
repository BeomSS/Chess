import 'chess_color.dart';

enum GameStatus {
  ongoing,
  whiteWin,
  blackWin,
  draw;

  bool get isFinished => this != GameStatus.ongoing;

  ChessColor? get winner => switch (this) {
        GameStatus.whiteWin => ChessColor.white,
        GameStatus.blackWin => ChessColor.black,
        _ => null,
      };
}

enum GameEndReason {
  none,
  checkmate,
  stalemate,
  insufficientMaterial,
  threefoldRepetition,
  fiftyMoveRule,
  timeout,
  resignation,
  agreement,
}

class GameResult {
  const GameResult({
    required this.status,
    this.reason = GameEndReason.none,
  });

  static const GameResult ongoing = GameResult(status: GameStatus.ongoing);

  factory GameResult.checkmate({required ChessColor winner}) => GameResult(
        status: winner.isWhite ? GameStatus.whiteWin : GameStatus.blackWin,
        reason: GameEndReason.checkmate,
      );

  factory GameResult.timeout({required ChessColor winner}) => GameResult(
        status: winner.isWhite ? GameStatus.whiteWin : GameStatus.blackWin,
        reason: GameEndReason.timeout,
      );

  factory GameResult.resignation({required ChessColor winner}) => GameResult(
        status: winner.isWhite ? GameStatus.whiteWin : GameStatus.blackWin,
        reason: GameEndReason.resignation,
      );

  factory GameResult.draw(GameEndReason reason) => GameResult(
        status: GameStatus.draw,
        reason: reason,
      );

  final GameStatus status;
  final GameEndReason reason;

  bool get isTimeout => reason == GameEndReason.timeout;
  bool get isCheckmate => reason == GameEndReason.checkmate;
  bool get isResignation => reason == GameEndReason.resignation;
}
