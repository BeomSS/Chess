import '../../engine/engine.dart';
import 'match_rules.dart';

/// User's chosen side preference when starting a Chess match.
enum ColorPreference {
  white,
  black,
  random;
}

/// Serializable snapshot of an unfinished Chess match for offline resume ("이어하기").
class SavedMatch {
  const SavedMatch({
    required this.difficulty,
    required this.humanColor,
    required this.uciMoves,
    required this.updatedAtIso,
    this.colorPreference = ColorPreference.white,
    this.rules = const MatchRules(),
    this.undosUsed = 0,
    this.whiteRemainingSeconds,
    this.blackRemainingSeconds,
  });

  factory SavedMatch.fromJson(Map<String, dynamic> json) {
    final diffIdx = (json['difficulty'] as int? ?? 1)
        .clamp(0, AiDifficulty.values.length - 1);
    final colorCode = json['humanColor'] as int? ?? ChessColor.white.code;
    final resolvedColor = ChessColor.fromCode(colorCode);
    final prefIdx = json['colorPreference'] as int?;
    final preference = prefIdx != null &&
            prefIdx >= 0 &&
            prefIdx < ColorPreference.values.length
        ? ColorPreference.values[prefIdx]
        : (resolvedColor.isBlack
            ? ColorPreference.black
            : ColorPreference.white);
    final rawMoves = (json['uciMoves'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList(growable: false);
    final rawRules = json['rules'];
    final rules = rawRules is Map<String, dynamic>
        ? MatchRules.fromJson(rawRules)
        : const MatchRules();

    return SavedMatch(
      difficulty: AiDifficulty.values[diffIdx],
      humanColor: resolvedColor,
      colorPreference: preference,
      rules: rules,
      undosUsed: json['undosUsed'] as int? ?? 0,
      uciMoves: rawMoves,
      whiteRemainingSeconds: json['whiteRemainingSeconds'] as int?,
      blackRemainingSeconds: json['blackRemainingSeconds'] as int?,
      updatedAtIso:
          json['updatedAt'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  final AiDifficulty difficulty;
  final ChessColor humanColor;
  final ColorPreference colorPreference;
  final MatchRules rules;
  final int undosUsed;
  final List<String> uciMoves;
  final int? whiteRemainingSeconds;
  final int? blackRemainingSeconds;
  final String updatedAtIso;

  int get moveCount => uciMoves.length;

  /// Replays stored UCI moves into an immutable [ChessBoardState].
  ChessBoardState toBoardState({
    ChessRuleEngine ruleEngine = const ChessRuleEngine(),
  }) =>
      ruleEngine.replayUciMoves(uciMoves);

  Map<String, dynamic> toJson() => {
        'difficulty': difficulty.index,
        'humanColor': humanColor.code,
        'colorPreference': colorPreference.index,
        'rules': rules.toJson(),
        'undosUsed': undosUsed,
        'uciMoves': uciMoves,
        if (whiteRemainingSeconds != null)
          'whiteRemainingSeconds': whiteRemainingSeconds,
        if (blackRemainingSeconds != null)
          'blackRemainingSeconds': blackRemainingSeconds,
        'updatedAt': updatedAtIso,
      };
}
