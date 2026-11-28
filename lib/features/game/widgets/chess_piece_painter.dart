import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart';

/// Reusable widget rendering a weighted Polished 3D Chess piece via [ChessPiecePainter].
class ChessPieceWidget extends StatelessWidget {
  const ChessPieceWidget({
    super.key,
    required this.piece,
    this.size = 48,
    this.showShadow = true,
  });

  final ChessPiece piece;
  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: ChessPiecePainter(
          piece: piece,
          showShadow: showShadow,
        ),
      ),
    );
  }
}

/// Renders weighty, classic-proportioned Staunton Chess pieces with a Polished 3D
/// finish:
/// 1. Grounded contact shadow beneath the broad pedestal base
/// 2. Multi-stop cylindrical lighting gradient (lathe-turned volume)
/// 3. Sculpted collar/base rings and crisp architectural silhouette strokes
/// 4. Glossy upper-left specular highlights & spherical pearl/finial glints
class ChessPiecePainter extends CustomPainter {
  const ChessPiecePainter({
    required this.piece,
    this.showShadow = true,
  });

  final ChessPiece piece;
  final bool showShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    if (s <= 0) return;

    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    paintPiece(canvas, s, piece, showShadow: showShadow);

    canvas.restore();
  }

  /// Static entry point reusable by both board painter and standalone widgets.
  static void paintPiece(
    Canvas canvas,
    double s,
    ChessPiece piece, {
    bool showShadow = true,
  }) {
    final isWhite = piece.color.isWhite;

    // 1. Grounded contact shadow beneath piece base
    if (showShadow) {
      _drawGroundedShadow(canvas, s, piece.type);
    }

    // 2. Render piece-specific sculpted geometry
    switch (piece.type) {
      case PieceType.pawn:
        _drawPawn(canvas, s, isWhite);
      case PieceType.rook:
        _drawRook(canvas, s, isWhite);
      case PieceType.knight:
        _drawKnight(canvas, s, isWhite);
      case PieceType.bishop:
        _drawBishop(canvas, s, isWhite);
      case PieceType.queen:
        _drawQueen(canvas, s, isWhite);
      case PieceType.king:
        _drawKing(canvas, s, isWhite);
    }
  }

  static void _drawGroundedShadow(Canvas canvas, double s, PieceType type) {
    final widthFactor = switch (type) {
      PieceType.pawn => 0.64,
      PieceType.king || PieceType.queen => 0.78,
      _ => 0.72,
    };
    final shadowRect = Rect.fromCenter(
      center: Offset(s * 0.515, s * 0.895),
      width: s * widthFactor,
      height: s * 0.135,
    );

    final softShadow = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.black.withValues(alpha: 0.42),
          Colors.black.withValues(alpha: 0.18),
          Colors.black.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(shadowRect);
    canvas.drawOval(shadowRect, softShadow);

    // Crisp contact occlusion right under the rim
    final contactRect = Rect.fromCenter(
      center: Offset(s * 0.505, s * 0.88),
      width: s * (widthFactor * 0.86),
      height: s * 0.065,
    );
    canvas.drawOval(
      contactRect,
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );
  }

  /// Multi-stop horizontal cylindrical gradient simulating studio key light from
  /// upper-left + soft fill bounce on the right edge.
  static Paint _bodyFill(double s, bool isWhite, {double topY = 0.1, double botY = 0.9}) {
    final rect = Rect.fromLTRB(s * 0.14, s * topY, s * 0.86, s * botY);
    final colors = isWhite
        ? const [
            Color(0xFFEAE3D5), // left rim bounce
            Color(0xFFFFFFFF), // bright specular side
            Color(0xFFF6F1E7), // warm cream core
            Color(0xFFD8CEBC), // mid-shadow transition
            Color(0xFFB5A892), // deep core shadow
            Color(0xFFD2C7B4), // subtle right rim bounce
          ]
        : const [
            Color(0xFF394657), // left slate rim bounce
            Color(0xFF6B7F98), // polished cool specular band
            Color(0xFF3A4758), // dark slate midtone
            Color(0xFF1A222D), // obsidian core shadow
            Color(0xFF0E131B), // deepest shadow trough
            Color(0xFF2B3747), // right edge bounce
          ];
    return Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: colors,
        stops: const [0.0, 0.24, 0.44, 0.68, 0.86, 1.0],
      ).createShader(rect);
  }

  /// Vertical subtle shading overlay (slightly brighter crown, grounded base).
  static Paint _verticalShade(double s, bool isWhite) {
    return Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isWhite
            ? [
                Colors.white.withValues(alpha: 0.20),
                Colors.transparent,
                const Color(0xFF5A4E3C).withValues(alpha: 0.16),
              ]
            : [
                const Color(0xFFB8CCE4).withValues(alpha: 0.14),
                Colors.transparent,
                Colors.black.withValues(alpha: 0.28),
              ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, s, s));
  }

  static Paint _outlinePaint(double s, bool isWhite) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = (s * 0.024).clamp(0.9, 2.2)
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = isWhite ? const Color(0xFF3E3830) : const Color(0xFF080C12);

  static Paint _innerRimPaint(double s, bool isWhite) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = (s * 0.015).clamp(0.6, 1.4)
    ..strokeCap = StrokeCap.round
    ..color = isWhite
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFFAEC3DC).withValues(alpha: 0.34);

  static Paint _ringAccentPaint(double s, bool isWhite) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = (s * 0.019).clamp(0.75, 1.8)
    ..strokeCap = StrokeCap.round
    ..color = isWhite
        ? const Color(0xFF7B6F5E).withValues(alpha: 0.55)
        : const Color(0xFF9FB4CC).withValues(alpha: 0.42);

  /// Draws a filled + shaded + outlined path in one helper.
  static void _paintSculptedPath(Canvas canvas, double s, Path path, bool isWhite) {
    canvas.drawPath(path, _bodyFill(s, isWhite));
    canvas.drawPath(path, _verticalShade(s, isWhite));
    canvas.drawPath(path, _outlinePaint(s, isWhite));
  }

  /// Draws a glossy spherical finial/bead with radial off-center specular glint.
  static void _drawSphere(
    Canvas canvas,
    double s,
    Offset center,
    double radius,
    bool isWhite,
  ) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final fill = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.36, -0.38),
        radius: 0.92,
        colors: isWhite
            ? const [
                Color(0xFFFFFFFF),
                Color(0xFFF3EDE1),
                Color(0xFFCBBFA9),
                Color(0xFFA89A82),
              ]
            : const [
                Color(0xFF8FA6C2),
                Color(0xFF425166),
                Color(0xFF1A222D),
                Color(0xFF0C1118),
              ],
        stops: const [0.0, 0.36, 0.76, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, fill);
    canvas.drawCircle(center, radius, _outlinePaint(s, isWhite));

    // Crisp specular pinpoint highlight
    canvas.drawCircle(
      Offset(center.dx - radius * 0.32, center.dy - radius * 0.32),
      radius * 0.24,
      Paint()
        ..color = Colors.white.withValues(alpha: isWhite ? 0.92 : 0.48)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (s * 0.008).clamp(0.4, 2.0)),
    );
  }

  /// Draws a sculpted curved specular streak along a vertical torso or pedestal.
  static void _drawSpecularStreak(
    Canvas canvas,
    double s,
    Path streakPath,
    bool isWhite, {
    double widthFactor = 0.032,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * widthFactor
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: isWhite ? 0.72 : 0.28)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, (s * 0.012).clamp(0.5, 2.4));
    canvas.drawPath(streakPath, paint);
  }

  /// Draws a standard weighted double-tiered Staunton base.
  static Path _buildWeightedBasePath(
    double s, {
    required double baseHalfW,
    required double waistHalfW,
    required double waistY,
  }) {
    final cx = s * 0.5;
    final p = Path();
    // Bottom edge with gentle 3D elliptical curve
    p.moveTo(cx - s * baseHalfW, s * 0.855);
    p.quadraticBezierTo(cx, s * 0.90, cx + s * baseHalfW, s * 0.855);
    // Lower pedestal bevel up
    p.lineTo(cx + s * baseHalfW, s * 0.81);
    p.quadraticBezierTo(
      cx + s * (baseHalfW * 0.94),
      s * 0.76,
      cx + s * (baseHalfW * 0.80),
      s * 0.745,
    );
    // Taper up to waist
    p.quadraticBezierTo(
      cx + s * (waistHalfW * 1.18),
      s * ((0.745 + waistY) * 0.5),
      cx + s * waistHalfW,
      s * waistY,
    );
    // Across waist
    p.lineTo(cx - s * waistHalfW, s * waistY);
    // Down left side mirror
    p.quadraticBezierTo(
      cx - s * (waistHalfW * 1.18),
      s * ((0.745 + waistY) * 0.5),
      cx - s * (baseHalfW * 0.80),
      s * 0.745,
    );
    p.quadraticBezierTo(
      cx - s * (baseHalfW * 0.94),
      s * 0.76,
      cx - s * baseHalfW,
      s * 0.81,
    );
    p.close();
    return p;
  }

  /// Draws curved pedestal molding grooves on a weighted base.
  static void _drawBaseRings(
    Canvas canvas,
    double s, {
    required double baseHalfW,
    required bool isWhite,
  }) {
    final cx = s * 0.5;
    final ring = _ringAccentPaint(s, isWhite);
    final p1 = Path()
      ..moveTo(cx - s * (baseHalfW * 0.96), s * 0.812)
      ..quadraticBezierTo(cx, s * 0.848, cx + s * (baseHalfW * 0.96), s * 0.812);
    canvas.drawPath(p1, ring);

    final p2 = Path()
      ..moveTo(cx - s * (baseHalfW * 0.79), s * 0.752)
      ..quadraticBezierTo(cx, s * 0.782, cx + s * (baseHalfW * 0.79), s * 0.752);
    canvas.drawPath(p2, ring);

    // Subtle specular glint on base left front
    final baseGlint = Path()
      ..moveTo(cx - s * (baseHalfW * 0.65), s * 0.822)
      ..quadraticBezierTo(
        cx - s * (baseHalfW * 0.32),
        s * 0.838,
        cx - s * (baseHalfW * 0.08),
        s * 0.838,
      );
    _drawSpecularStreak(canvas, s, baseGlint, isWhite, widthFactor: 0.022);
  }

  // ── PAWN ───────────────────────────────────────────────────────────────────
  static void _drawPawn(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;
    final body = _buildWeightedBasePath(
      s,
      baseHalfW: 0.285,
      waistHalfW: 0.115,
      waistY: 0.45,
    );
    _paintSculptedPath(canvas, s, body, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.285, isWhite: isWhite);

    // Torso specular streak
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.06, s * 0.48)
        ..quadraticBezierTo(cx - s * 0.10, s * 0.62, cx - s * 0.16, s * 0.73),
      isWhite,
      widthFactor: 0.028,
    );

    // Flared collar ring
    final collarRect = Rect.fromCenter(
      center: Offset(cx, s * 0.445),
      width: s * 0.34,
      height: s * 0.085,
    );
    final collarPath = Path()
      ..addRRect(RRect.fromRectAndRadius(collarRect, Radius.circular(s * 0.045)));
    _paintSculptedPath(canvas, s, collarPath, isWhite);

    // Spherical glossy head
    _drawSphere(canvas, s, Offset(cx, s * 0.31), s * 0.145, isWhite);
  }

  // ── ROOK ───────────────────────────────────────────────────────────────────
  static void _drawRook(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;
    // Broad tower base + tapered shaft
    final tower = Path()
      ..moveTo(cx - s * 0.315, s * 0.855)
      ..quadraticBezierTo(cx, s * 0.898, cx + s * 0.315, s * 0.855)
      ..lineTo(cx + s * 0.315, s * 0.805)
      ..quadraticBezierTo(cx + s * 0.28, s * 0.75, cx + s * 0.23, s * 0.735)
      ..lineTo(cx + s * 0.185, s * 0.41)
      ..lineTo(cx + s * 0.245, s * 0.355)
      // Right battlement turret
      ..lineTo(cx + s * 0.245, s * 0.20)
      ..lineTo(cx + s * 0.145, s * 0.20)
      ..lineTo(cx + s * 0.145, s * 0.275)
      ..lineTo(cx + s * 0.055, s * 0.275)
      // Center merlon
      ..lineTo(cx + s * 0.055, s * 0.20)
      ..lineTo(cx - s * 0.055, s * 0.20)
      ..lineTo(cx - s * 0.055, s * 0.275)
      ..lineTo(cx - s * 0.145, s * 0.275)
      // Left battlement turret
      ..lineTo(cx - s * 0.145, s * 0.20)
      ..lineTo(cx - s * 0.245, s * 0.20)
      ..lineTo(cx - s * 0.245, s * 0.355)
      ..lineTo(cx - s * 0.185, s * 0.41)
      ..lineTo(cx - s * 0.23, s * 0.735)
      ..quadraticBezierTo(cx - s * 0.28, s * 0.75, cx - s * 0.315, s * 0.805)
      ..close();

    _paintSculptedPath(canvas, s, tower, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.315, isWhite: isWhite);

    // Upper turret cornice lines
    final ring = _ringAccentPaint(s, isWhite);
    canvas.drawPath(
      Path()
        ..moveTo(cx - s * 0.235, s * 0.355)
        ..quadraticBezierTo(cx, s * 0.382, cx + s * 0.235, s * 0.355),
      ring,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - s * 0.185, s * 0.41)
        ..quadraticBezierTo(cx, s * 0.432, cx + s * 0.185, s * 0.41),
      ring,
    );

    // Vertical cylindrical specular streak down left side of tower
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.115, s * 0.435)
        ..lineTo(cx - s * 0.14, s * 0.72),
      isWhite,
      widthFactor: 0.036,
    );
    // Left merlon top glint
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.205, s * 0.225)
        ..lineTo(cx - s * 0.205, s * 0.335),
      isWhite,
      widthFactor: 0.022,
    );
  }

  // ── KNIGHT ─────────────────────────────────────────────────────────────────
  static void _drawKnight(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;

    // 1. Solid weighted circular pedestal base
    final base = Path()
      ..moveTo(cx - s * 0.315, s * 0.855)
      ..quadraticBezierTo(cx, s * 0.90, cx + s * 0.315, s * 0.855)
      ..lineTo(cx + s * 0.315, s * 0.805)
      ..quadraticBezierTo(cx + s * 0.28, s * 0.745, cx + s * 0.235, s * 0.735)
      ..quadraticBezierTo(cx, s * 0.765, cx - s * 0.235, s * 0.735)
      ..quadraticBezierTo(cx - s * 0.28, s * 0.745, cx - s * 0.315, s * 0.805)
      ..close();

    // 2. Muscular sculpted Staunton horse head & arched crest facing left
    final horse = Path()
      // Start at lower-left chest meeting pedestal
      ..moveTo(cx - s * 0.22, s * 0.745)
      // Proud curved chest rising under jaw
      ..cubicTo(
        cx - s * 0.22,
        s * 0.61,
        cx - s * 0.11,
        s * 0.535,
        cx - s * 0.075,
        s * 0.485,
      )
      // Under-chin notch to sculpted muzzle
      ..cubicTo(
        cx - s * 0.145,
        s * 0.515,
        cx - s * 0.225,
        s * 0.525,
        cx - s * 0.275,
        s * 0.485,
      )
      // Blunt noble snout & nostril flare
      ..cubicTo(
        cx - s * 0.315,
        s * 0.455,
        cx - s * 0.31,
        s * 0.395,
        cx - s * 0.255,
        s * 0.355,
      )
      // Bridge of nose up to sculpted brow
      ..cubicTo(
        cx - s * 0.185,
        s * 0.305,
        cx - s * 0.135,
        s * 0.255,
        cx - s * 0.095,
        s * 0.215,
      )
      // Forward pointed ear
      ..lineTo(cx - s * 0.115, s * 0.135)
      ..quadraticBezierTo(cx - s * 0.035, s * 0.155, cx + s * 0.015, s * 0.195)
      // Second back ear / crown crest
      ..quadraticBezierTo(cx + s * 0.065, s * 0.145, cx + s * 0.095, s * 0.165)
      // Sweeping muscular arched mane down the right side
      ..cubicTo(
        cx + s * 0.255,
        s * 0.235,
        cx + s * 0.31,
        s * 0.425,
        cx + s * 0.275,
        s * 0.595,
      )
      ..cubicTo(
        cx + s * 0.255,
        s * 0.67,
        cx + s * 0.24,
        s * 0.715,
        cx + s * 0.23,
        s * 0.745,
      )
      ..quadraticBezierTo(cx, s * 0.775, cx - s * 0.22, s * 0.745)
      ..close();

    _paintSculptedPath(canvas, s, horse, isWhite);

    // Sculpted mane crest ridge shading (gives strong 3D side relief)
    final maneRidge = Path()
      ..moveTo(cx + s * 0.055, s * 0.205)
      ..cubicTo(
        cx + s * 0.185,
        s * 0.285,
        cx + s * 0.225,
        s * 0.455,
        cx + s * 0.175,
        s * 0.695,
      );
    canvas.drawPath(
      maneRidge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.022).clamp(0.8, 2.0)
        ..strokeCap = StrokeCap.round
        ..color = isWhite
            ? const Color(0xFF8C7E6B).withValues(alpha: 0.48)
            : const Color(0xFF9EB5CF).withValues(alpha: 0.34),
    );

    // Cheekbone / jaw contour line
    final jawLine = Path()
      ..moveTo(cx - s * 0.075, s * 0.485)
      ..quadraticBezierTo(cx - s * 0.02, s * 0.45, cx + s * 0.01, s * 0.39);
    canvas.drawPath(jawLine, _ringAccentPaint(s, isWhite));

    // Defined noble eye
    final eyeCenter = Offset(cx - s * 0.105, s * 0.325);
    canvas.drawOval(
      Rect.fromCenter(center: eyeCenter, width: s * 0.055, height: s * 0.036),
      Paint()..color = isWhite ? const Color(0xFF2B251F) : const Color(0xFFDDE6F2),
    );
    canvas.drawCircle(
      Offset(eyeCenter.dx - s * 0.008, eyeCenter.dy - s * 0.005),
      s * 0.009,
      Paint()..color = isWhite ? Colors.white : const Color(0xFF141B24),
    );

    // Subtle nostril accent
    canvas.drawCircle(
      Offset(cx - s * 0.245, s * 0.425),
      s * 0.015,
      Paint()
        ..color = isWhite
            ? const Color(0xFF4A4238).withValues(alpha: 0.8)
            : const Color(0xFF9EB5CF).withValues(alpha: 0.55),
    );

    // Specular glossy highlight along forehead, snout, and arched shoulder
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.06, s * 0.225)
        ..quadraticBezierTo(cx - s * 0.145, s * 0.31, cx - s * 0.23, s * 0.375),
      isWhite,
      widthFactor: 0.026,
    );
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.04, s * 0.52)
        ..quadraticBezierTo(cx - s * 0.12, s * 0.61, cx - s * 0.135, s * 0.705),
      isWhite,
      widthFactor: 0.028,
    );

    // Paint pedestal base on top of lower neck join for crisp lathe collar
    _paintSculptedPath(canvas, s, base, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.315, isWhite: isWhite);
  }

  // ── BISHOP ─────────────────────────────────────────────────────────────────
  static void _drawBishop(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;

    // 1. Weighted base & tapered column
    final body = _buildWeightedBasePath(
      s,
      baseHalfW: 0.31,
      waistHalfW: 0.11,
      waistY: 0.49,
    );
    _paintSculptedPath(canvas, s, body, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.31, isWhite: isWhite);

    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.06, s * 0.52)
        ..quadraticBezierTo(cx - s * 0.10, s * 0.63, cx - s * 0.16, s * 0.73),
      isWhite,
      widthFactor: 0.028,
    );

    // 2. Sculpted miter head (teardrop crown)
    final miter = Path()
      ..moveTo(cx - s * 0.135, s * 0.485)
      ..cubicTo(
        cx - s * 0.215,
        s * 0.39,
        cx - s * 0.175,
        s * 0.245,
        cx,
        s * 0.18,
      )
      ..cubicTo(
        cx + s * 0.175,
        s * 0.245,
        cx + s * 0.215,
        s * 0.39,
        cx + s * 0.135,
        s * 0.485,
      )
      ..quadraticBezierTo(cx, s * 0.515, cx - s * 0.135, s * 0.485)
      ..close();
    _paintSculptedPath(canvas, s, miter, isWhite);

    // Classic diagonal liturgical cleft cut on the miter
    final cleft = Path()
      ..moveTo(cx + s * 0.035, s * 0.255)
      ..lineTo(cx + s * 0.115, s * 0.355);
    canvas.drawPath(
      cleft,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.032).clamp(1.2, 3.0)
        ..strokeCap = StrokeCap.round
        ..color = isWhite ? const Color(0xFF4A4238) : const Color(0xFF0A0F16),
    );
    canvas.drawPath(
      cleft,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.011).clamp(0.5, 1.2)
        ..strokeCap = StrokeCap.round
        ..color = isWhite
            ? const Color(0xFFF6F1E7).withValues(alpha: 0.4)
            : const Color(0xFF8EA7C4).withValues(alpha: 0.45),
    );

    // Miter glossy specular curve
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.055, s * 0.235)
        ..quadraticBezierTo(cx - s * 0.125, s * 0.33, cx - s * 0.095, s * 0.44),
      isWhite,
      widthFactor: 0.026,
    );

    // Double collar ring
    final collar = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, s * 0.49),
            width: s * 0.35,
            height: s * 0.075,
          ),
          Radius.circular(s * 0.04),
        ),
      );
    _paintSculptedPath(canvas, s, collar, isWhite);

    // Top spherical finial
    _drawSphere(canvas, s, Offset(cx, s * 0.145), s * 0.058, isWhite);
  }

  // ── QUEEN ──────────────────────────────────────────────────────────────────
  static void _drawQueen(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;

    // 1. Regal weighted base & hourglass torso
    final body = _buildWeightedBasePath(
      s,
      baseHalfW: 0.335,
      waistHalfW: 0.135,
      waistY: 0.48,
    );
    _paintSculptedPath(canvas, s, body, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.335, isWhite: isWhite);

    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.075, s * 0.51)
        ..quadraticBezierTo(cx - s * 0.12, s * 0.63, cx - s * 0.18, s * 0.73),
      isWhite,
      widthFactor: 0.03,
    );

    // 2. Five-pointed regal coronet
    final tipOffsets = [
      Offset(cx - s * 0.285, s * 0.235),
      Offset(cx - s * 0.145, s * 0.185),
      Offset(cx, s * 0.16),
      Offset(cx + s * 0.145, s * 0.185),
      Offset(cx + s * 0.285, s * 0.235),
    ];

    final crown = Path()
      ..moveTo(cx - s * 0.175, s * 0.475)
      ..lineTo(tipOffsets[0].dx, tipOffsets[0].dy)
      ..lineTo(cx - s * 0.17, s * 0.355)
      ..lineTo(tipOffsets[1].dx, tipOffsets[1].dy)
      ..lineTo(cx - s * 0.065, s * 0.34)
      ..lineTo(tipOffsets[2].dx, tipOffsets[2].dy)
      ..lineTo(cx + s * 0.065, s * 0.34)
      ..lineTo(tipOffsets[3].dx, tipOffsets[3].dy)
      ..lineTo(cx + s * 0.17, s * 0.355)
      ..lineTo(tipOffsets[4].dx, tipOffsets[4].dy)
      ..lineTo(cx + s * 0.175, s * 0.475)
      ..quadraticBezierTo(cx, s * 0.505, cx - s * 0.175, s * 0.475)
      ..close();
    _paintSculptedPath(canvas, s, crown, isWhite);

    // Coronet base band
    final band = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, s * 0.48),
            width: s * 0.39,
            height: s * 0.075,
          ),
          Radius.circular(s * 0.04),
        ),
      );
    _paintSculptedPath(canvas, s, band, isWhite);

    // 3D pearls atop each coronet spike
    for (final tip in tipOffsets) {
      _drawSphere(canvas, s, tip, s * 0.04, isWhite);
    }

    // Specular glint on left coronet facet
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.125, s * 0.245)
        ..lineTo(cx - s * 0.11, s * 0.43),
      isWhite,
      widthFactor: 0.022,
    );
  }

  // ── KING ───────────────────────────────────────────────────────────────────
  static void _drawKing(Canvas canvas, double s, bool isWhite) {
    final cx = s * 0.5;

    // 1. Royal Cross Finial (sculpted thick cross)
    final cross = Path()
      // Vertical stem
      ..moveTo(cx - s * 0.036, s * 0.075)
      ..lineTo(cx + s * 0.036, s * 0.075)
      ..lineTo(cx + s * 0.036, s * 0.13)
      ..lineTo(cx + s * 0.10, s * 0.13)
      ..lineTo(cx + s * 0.10, s * 0.19)
      ..lineTo(cx + s * 0.036, s * 0.19)
      ..lineTo(cx + s * 0.036, s * 0.26)
      ..lineTo(cx - s * 0.036, s * 0.26)
      ..lineTo(cx - s * 0.036, s * 0.19)
      ..lineTo(cx - s * 0.10, s * 0.19)
      ..lineTo(cx - s * 0.10, s * 0.13)
      ..lineTo(cx - s * 0.036, s * 0.13)
      ..close();
    _paintSculptedPath(canvas, s, cross, isWhite);

    // 2. Heavy majestic base & torso
    final body = _buildWeightedBasePath(
      s,
      baseHalfW: 0.345,
      waistHalfW: 0.15,
      waistY: 0.495,
    );
    _paintSculptedPath(canvas, s, body, isWhite);
    _drawBaseRings(canvas, s, baseHalfW: 0.345, isWhite: isWhite);

    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.08, s * 0.525)
        ..quadraticBezierTo(cx - s * 0.13, s * 0.635, cx - s * 0.19, s * 0.735),
      isWhite,
      widthFactor: 0.032,
    );

    // 3. Flared royal crown head
    final crownHead = Path()
      ..moveTo(cx - s * 0.18, s * 0.49)
      ..cubicTo(
        cx - s * 0.265,
        s * 0.39,
        cx - s * 0.25,
        s * 0.27,
        cx - s * 0.115,
        s * 0.255,
      )
      ..quadraticBezierTo(cx, s * 0.23, cx + s * 0.115, s * 0.255)
      ..cubicTo(
        cx + s * 0.25,
        s * 0.27,
        cx + s * 0.265,
        s * 0.39,
        cx + s * 0.18,
        s * 0.49,
      )
      ..quadraticBezierTo(cx, s * 0.52, cx - s * 0.18, s * 0.49)
      ..close();
    _paintSculptedPath(canvas, s, crownHead, isWhite);

    // Center imperial rib line on crown
    canvas.drawPath(
      Path()
        ..moveTo(cx, s * 0.255)
        ..lineTo(cx, s * 0.48),
      _ringAccentPaint(s, isWhite),
    );

    // Crown specular highlight
    _drawSpecularStreak(
      canvas,
      s,
      Path()
        ..moveTo(cx - s * 0.125, s * 0.285)
        ..quadraticBezierTo(cx - s * 0.165, s * 0.365, cx - s * 0.125, s * 0.455),
      isWhite,
      widthFactor: 0.028,
    );

    // Sculpted double royal collar ring
    final collar = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, s * 0.495),
            width: s * 0.415,
            height: s * 0.082,
          ),
          Radius.circular(s * 0.042),
        ),
      );
    _paintSculptedPath(canvas, s, collar, isWhite);

    // Subtle inner rim highlight on collar
    canvas.drawPath(
      Path()
        ..moveTo(cx - s * 0.165, s * 0.478)
        ..quadraticBezierTo(cx - s * 0.04, s * 0.492, cx + s * 0.06, s * 0.485),
      _innerRimPaint(s, isWhite),
    );
  }

  @override
  bool shouldRepaint(covariant ChessPiecePainter oldDelegate) =>
      oldDelegate.piece != piece || oldDelegate.showShadow != showShadow;
}
