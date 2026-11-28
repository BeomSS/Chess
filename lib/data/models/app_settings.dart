/// Theme preference supporting System, Modern Light Slate & Cream, and Dark Slate.
enum AppThemePreference {
  system,
  light,
  dark,
}

/// User-configurable Chess gameplay & visual preferences (stored offline).
class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.showLegalMoves = true,
    this.showCoordinates = true,
    this.autoFlipLocal2p = false,
    this.soundEnabled = true,
    this.hapticEnabled = true,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final themeIdx = (json['themePreference'] as int? ?? 0)
        .clamp(0, AppThemePreference.values.length - 1);
    return AppSettings(
      themePreference: AppThemePreference.values[themeIdx],
      showLegalMoves: json['showLegalMoves'] as bool? ?? true,
      showCoordinates: json['showCoordinates'] as bool? ?? true,
      autoFlipLocal2p: json['autoFlipLocal2p'] as bool? ?? false,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      hapticEnabled: json['hapticEnabled'] as bool? ?? true,
    );
  }

  /// Light Slate & Cream, Dark Slate, or follow device system appearance.
  final AppThemePreference themePreference;

  /// Shows clean dot/ring destination indicators when a piece is selected.
  final bool showLegalMoves;

  /// Displays `a–h` and `1–8` coordinates along the board perimeter.
  final bool showCoordinates;

  /// Automatically rotates the board to the active side in Local 2P mode.
  final bool autoFlipLocal2p;

  /// Plays offline wooden piece move, capture, check, and match sound effects.
  final bool soundEnabled;

  /// Triggers subtle haptic feedback on piece moves, checks, and game end.
  final bool hapticEnabled;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    bool? showLegalMoves,
    bool? showCoordinates,
    bool? autoFlipLocal2p,
    bool? soundEnabled,
    bool? hapticEnabled,
  }) =>
      AppSettings(
        themePreference: themePreference ?? this.themePreference,
        showLegalMoves: showLegalMoves ?? this.showLegalMoves,
        showCoordinates: showCoordinates ?? this.showCoordinates,
        autoFlipLocal2p: autoFlipLocal2p ?? this.autoFlipLocal2p,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      );

  Map<String, dynamic> toJson() => {
        'themePreference': themePreference.index,
        'showLegalMoves': showLegalMoves,
        'showCoordinates': showCoordinates,
        'autoFlipLocal2p': autoFlipLocal2p,
        'soundEnabled': soundEnabled,
        'hapticEnabled': hapticEnabled,
      };
}
