import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for Theme 1: Modern Slate & Cream (Light & Dark Slate).
@immutable
class ChessPalette extends ThemeExtension<ChessPalette> {
  const ChessPalette({
    required this.isDark,
    required this.surface,
    required this.card,
    required this.subtleSurface,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.accentSlate,
    required this.accentGold,
    required this.dangerCrimson,
    required this.winEmerald,
    required this.boardLightSquare,
    required this.boardDarkSquare,
    required this.boardFrame,
    required this.boardFrameTrim,
    required this.selectedSquare,
    required this.lastMoveSquare,
    required this.hintSquare,
    required this.legalMoveDot,
    required this.checkHalo,
    required this.heroGradientStart,
    required this.heroGradientEnd,
    required this.heroTextPrimary,
    required this.heroTextSecondary,
    required this.primaryButtonBg,
    required this.primaryButtonFg,
    required this.cardBorder,
  });

  final bool isDark;
  final Color surface;
  final Color card;
  final Color subtleSurface;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color accentSlate;
  final Color accentGold;
  final Color dangerCrimson;
  final Color winEmerald;

  final Color boardLightSquare;
  final Color boardDarkSquare;
  final Color boardFrame;
  final Color boardFrameTrim;
  final Color selectedSquare;
  final Color lastMoveSquare;
  final Color hintSquare;
  final Color legalMoveDot;
  final Color checkHalo;

  final Color heroGradientStart;
  final Color heroGradientEnd;
  final Color heroTextPrimary;
  final Color heroTextSecondary;
  final Color primaryButtonBg;
  final Color primaryButtonFg;
  final Color cardBorder;

  /// Light Modern Slate & Cream palette.
  static const ChessPalette light = ChessPalette(
    isDark: false,
    surface: Color(0xFFF3F1EC),
    card: Color(0xFFFCFBF8),
    subtleSurface: Color(0xFFE9E5DC),
    inkPrimary: Color(0xFF1A2330),
    inkSecondary: Color(0xFF5A6678),
    accentSlate: Color(0xFF3A526B),
    accentGold: Color(0xFFC49645),
    dangerCrimson: Color(0xFFC83A3A),
    winEmerald: Color(0xFF2B7A58),
    boardLightSquare: Color(0xFFEFECE4),
    boardDarkSquare: Color(0xFF667A8E),
    boardFrame: Color(0xFF263242),
    boardFrameTrim: Color(0xFFD6CFC0),
    selectedSquare: Color(0x88D9AA4A),
    lastMoveSquare: Color(0x66CEB45F),
    hintSquare: Color(0x773B82B6),
    legalMoveDot: Color(0x451A2330),
    checkHalo: Color(0xFFE03A3A),
    heroGradientStart: Color(0xFF283647),
    heroGradientEnd: Color(0xFF17212D),
    heroTextPrimary: Color(0xFFF6F3EC),
    heroTextSecondary: Color(0xFFC5D0DE),
    primaryButtonBg: Color(0xFF1C2634),
    primaryButtonFg: Color(0xFFF8F6F0),
    cardBorder: Color(0x243A526B),
  );

  /// Dark Slate & Soft Cream palette.
  static const ChessPalette dark = ChessPalette(
    isDark: true,
    surface: Color(0xFF111720),
    card: Color(0xFF19222E),
    subtleSurface: Color(0xFF232F3F),
    inkPrimary: Color(0xFFF2EFE8),
    inkSecondary: Color(0xFF9AA8BA),
    accentSlate: Color(0xFF7D9DBB),
    accentGold: Color(0xFFD8AF60),
    dangerCrimson: Color(0xFFE55B5B),
    winEmerald: Color(0xFF49A97D),
    boardLightSquare: Color(0xFFDDD7CA),
    boardDarkSquare: Color(0xFF4E6174),
    boardFrame: Color(0xFF0C1118),
    boardFrameTrim: Color(0xFF334357),
    selectedSquare: Color(0x99DFB459),
    lastMoveSquare: Color(0x6ED4BA64),
    hintSquare: Color(0x885DA6DC),
    legalMoveDot: Color(0x55121820),
    checkHalo: Color(0xFFEB4A4A),
    heroGradientStart: Color(0xFF222E3E),
    heroGradientEnd: Color(0xFF141C27),
    heroTextPrimary: Color(0xFFF4F1EA),
    heroTextSecondary: Color(0xFFA9B7C9),
    primaryButtonBg: Color(0xFFEBE6DB),
    primaryButtonFg: Color(0xFF141C26),
    cardBorder: Color(0x337D9DBB),
  );

  @override
  ChessPalette copyWith({
    bool? isDark,
    Color? surface,
    Color? card,
    Color? subtleSurface,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? accentSlate,
    Color? accentGold,
    Color? dangerCrimson,
    Color? winEmerald,
    Color? boardLightSquare,
    Color? boardDarkSquare,
    Color? boardFrame,
    Color? boardFrameTrim,
    Color? selectedSquare,
    Color? lastMoveSquare,
    Color? hintSquare,
    Color? legalMoveDot,
    Color? checkHalo,
    Color? heroGradientStart,
    Color? heroGradientEnd,
    Color? heroTextPrimary,
    Color? heroTextSecondary,
    Color? primaryButtonBg,
    Color? primaryButtonFg,
    Color? cardBorder,
  }) =>
      ChessPalette(
        isDark: isDark ?? this.isDark,
        surface: surface ?? this.surface,
        card: card ?? this.card,
        subtleSurface: subtleSurface ?? this.subtleSurface,
        inkPrimary: inkPrimary ?? this.inkPrimary,
        inkSecondary: inkSecondary ?? this.inkSecondary,
        accentSlate: accentSlate ?? this.accentSlate,
        accentGold: accentGold ?? this.accentGold,
        dangerCrimson: dangerCrimson ?? this.dangerCrimson,
        winEmerald: winEmerald ?? this.winEmerald,
        boardLightSquare: boardLightSquare ?? this.boardLightSquare,
        boardDarkSquare: boardDarkSquare ?? this.boardDarkSquare,
        boardFrame: boardFrame ?? this.boardFrame,
        boardFrameTrim: boardFrameTrim ?? this.boardFrameTrim,
        selectedSquare: selectedSquare ?? this.selectedSquare,
        lastMoveSquare: lastMoveSquare ?? this.lastMoveSquare,
        hintSquare: hintSquare ?? this.hintSquare,
        legalMoveDot: legalMoveDot ?? this.legalMoveDot,
        checkHalo: checkHalo ?? this.checkHalo,
        heroGradientStart: heroGradientStart ?? this.heroGradientStart,
        heroGradientEnd: heroGradientEnd ?? this.heroGradientEnd,
        heroTextPrimary: heroTextPrimary ?? this.heroTextPrimary,
        heroTextSecondary: heroTextSecondary ?? this.heroTextSecondary,
        primaryButtonBg: primaryButtonBg ?? this.primaryButtonBg,
        primaryButtonFg: primaryButtonFg ?? this.primaryButtonFg,
        cardBorder: cardBorder ?? this.cardBorder,
      );

  @override
  ChessPalette lerp(ThemeExtension<ChessPalette>? other, double t) {
    if (other is! ChessPalette) return this;
    return ChessPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      accentSlate: Color.lerp(accentSlate, other.accentSlate, t)!,
      accentGold: Color.lerp(accentGold, other.accentGold, t)!,
      dangerCrimson: Color.lerp(dangerCrimson, other.dangerCrimson, t)!,
      winEmerald: Color.lerp(winEmerald, other.winEmerald, t)!,
      boardLightSquare: Color.lerp(boardLightSquare, other.boardLightSquare, t)!,
      boardDarkSquare: Color.lerp(boardDarkSquare, other.boardDarkSquare, t)!,
      boardFrame: Color.lerp(boardFrame, other.boardFrame, t)!,
      boardFrameTrim: Color.lerp(boardFrameTrim, other.boardFrameTrim, t)!,
      selectedSquare: Color.lerp(selectedSquare, other.selectedSquare, t)!,
      lastMoveSquare: Color.lerp(lastMoveSquare, other.lastMoveSquare, t)!,
      hintSquare: Color.lerp(hintSquare, other.hintSquare, t)!,
      legalMoveDot: Color.lerp(legalMoveDot, other.legalMoveDot, t)!,
      checkHalo: Color.lerp(checkHalo, other.checkHalo, t)!,
      heroGradientStart:
          Color.lerp(heroGradientStart, other.heroGradientStart, t)!,
      heroGradientEnd: Color.lerp(heroGradientEnd, other.heroGradientEnd, t)!,
      heroTextPrimary: Color.lerp(heroTextPrimary, other.heroTextPrimary, t)!,
      heroTextSecondary:
          Color.lerp(heroTextSecondary, other.heroTextSecondary, t)!,
      primaryButtonBg: Color.lerp(primaryButtonBg, other.primaryButtonBg, t)!,
      primaryButtonFg: Color.lerp(primaryButtonFg, other.primaryButtonFg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

/// Modern Slate & Cream theme factory supporting Light and Dark Slate modes.
class AppTheme {
  const AppTheme._();

  static ChessPalette paletteOf(BuildContext context) {
    final ext = Theme.of(context).extension<ChessPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark
        ? ChessPalette.dark
        : ChessPalette.light;
  }

  static ThemeData light({String? fontFamily}) =>
      _buildTheme(ChessPalette.light, fontFamily: fontFamily);
  static ThemeData dark({String? fontFamily}) =>
      _buildTheme(ChessPalette.dark, fontFamily: fontFamily);

  static ThemeData _buildTheme(ChessPalette p, {String? fontFamily}) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: p.accentSlate,
      brightness: brightness,
      surface: p.surface,
    ).copyWith(
      primary: p.accentSlate,
      secondary: p.accentGold,
      error: p.dangerCrimson,
      surface: p.surface,
      onSurface: p.inkPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.surface,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.inkPrimary,
        systemOverlayStyle:
            p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.cardBorder),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.cardBorder,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryButtonBg,
          foregroundColor: p.primaryButtonFg,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.inkPrimary,
          side: BorderSide(color: p.accentSlate.withValues(alpha: 0.38)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.subtleSurface,
        selectedColor: p.accentSlate,
        labelStyle: TextStyle(
          color: p.inkPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        side: BorderSide(color: p.cardBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
