/// Maximum allowed undo actions per match.
enum UndoLimit {
  unlimited(label: '무제한', maxCount: null),
  three(label: '3회', maxCount: 3),
  one(label: '1회', maxCount: 1),
  none(label: '금지', maxCount: 0);

  const UndoLimit({
    required this.label,
    required this.maxCount,
  });

  final String label;

  /// `null` means unlimited; otherwise exact cap per match.
  final int? maxCount;
}

/// Standard Chess clock preset (initial minutes + per-move increment seconds).
class TimeControlPreset {
  const TimeControlPreset({
    required this.minutes,
    required this.incrementSeconds,
  });

  final int minutes;
  final int incrementSeconds;

  String get shortLabel => '$minutes+$incrementSeconds';
}

/// Configurable Chess match rules (Chess clock + per-move increment + undo limit).
class MatchRules {
  const MatchRules({
    this.useTimeLimit = false,
    this.initialTimeMinutes = 10,
    this.incrementSeconds = 0,
    this.undoLimit = UndoLimit.unlimited,
  });

  static const int minMinutes = 1;
  static const int maxMinutes = 60;
  static const int minIncrementSeconds = 0;
  static const int maxIncrementSeconds = 30;

  static const List<TimeControlPreset> presets = [
    TimeControlPreset(minutes: 3, incrementSeconds: 2),
    TimeControlPreset(minutes: 5, incrementSeconds: 0),
    TimeControlPreset(minutes: 10, incrementSeconds: 0),
    TimeControlPreset(minutes: 15, incrementSeconds: 10),
  ];

  factory MatchRules.fromJson(Map<String, dynamic> json) {
    final undoIdx = (json['undoLimit'] as int? ?? 0)
        .clamp(0, UndoLimit.values.length - 1);
    final minutes = (json['initialTimeMinutes'] as int? ?? 10)
        .clamp(minMinutes, maxMinutes);
    final inc = (json['incrementSeconds'] as int? ?? 0)
        .clamp(minIncrementSeconds, maxIncrementSeconds);

    return MatchRules(
      useTimeLimit: json['useTimeLimit'] as bool? ?? false,
      initialTimeMinutes: minutes,
      incrementSeconds: inc,
      undoLimit: UndoLimit.values[undoIdx],
    );
  }

  /// Applies per-player Chess clock equally to both White and Black.
  final bool useTimeLimit;

  /// Initial clock minutes per player (`1..60`).
  final int initialTimeMinutes;

  /// Fischer increment added after each completed move (`0..30s`).
  final int incrementSeconds;

  /// Maximum undos allowed per match.
  final UndoLimit undoLimit;

  int get initialTimeSeconds => initialTimeMinutes * 60;

  String get timeControlCode => '$initialTimeMinutes+$incrementSeconds';

  MatchRules copyWith({
    bool? useTimeLimit,
    int? initialTimeMinutes,
    int? incrementSeconds,
    UndoLimit? undoLimit,
  }) =>
      MatchRules(
        useTimeLimit: useTimeLimit ?? this.useTimeLimit,
        initialTimeMinutes: (initialTimeMinutes ?? this.initialTimeMinutes)
            .clamp(minMinutes, maxMinutes),
        incrementSeconds: (incrementSeconds ?? this.incrementSeconds)
            .clamp(minIncrementSeconds, maxIncrementSeconds),
        undoLimit: undoLimit ?? this.undoLimit,
      );

  Map<String, dynamic> toJson() => {
        'useTimeLimit': useTimeLimit,
        'initialTimeMinutes': initialTimeMinutes,
        'incrementSeconds': incrementSeconds,
        'undoLimit': undoLimit.index,
      };
}
