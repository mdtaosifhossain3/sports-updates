import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// App identity.
class AppBrand {
  AppBrand._();
  static const name = 'Sports Updates';
  static const tagline = 'Live scores · Stats · News';
}

/// The Sports Updates mark: a ball that is half football, half cricket
/// (every sport the app covers) wrapped in two circular refresh arrows
/// (live match updates), on a royal-blue tile.
///
/// [background] false draws only the mark (used for the adaptive-icon
/// foreground and on blue surfaces).
class AppLogo extends StatelessWidget {
  final double size;
  final bool background;
  final bool rounded;

  const AppLogo({
    super.key,
    this.size = 64,
    this.background = true,
    this.rounded = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: AppLogoPainter(background: background, rounded: rounded),
      ),
    );
  }
}

class AppLogoPainter extends CustomPainter {
  final bool background;
  final bool rounded;
  const AppLogoPainter({this.background = true, this.rounded = true});

  static const _navy = Color(0xFF111735);
  static const _cricketRed = Color(0xFFE0313F);

  @override
  void paint(Canvas canvas, Size sz) {
    final s = sz.shortestSide;
    final rect = Offset.zero & Size.square(s);
    final tile = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.23));

    if (background) {
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4458F2), AppColors.primary, AppColors.primaryDeep],
          stops: [0, 0.5, 1],
        ).createShader(rect);
      rounded ? canvas.drawRRect(tile, bg) : canvas.drawRect(rect, bg);
      canvas.save();
      if (rounded) canvas.clipRRect(tile);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.8, -0.9),
            radius: 1.1,
            colors: [
              Colors.white.withValues(alpha: 0.14),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
      canvas.restore();
    }

    final c = Offset(s * 0.5, s * 0.5);
    _drawUpdateArrows(canvas, c, s);
    _drawBall(canvas, c, s * 0.215, s);
  }

  /// Two curved arrows chasing each other around the ball ("refresh").
  void _drawUpdateArrows(Canvas canvas, Offset c, double s) {
    final r = s * 0.335;
    final arc = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    final headPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.fill;
    final headEdge = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02
      ..strokeJoin = StrokeJoin.round;

    const sweep = math.pi * 0.68;
    for (final start in [-math.pi * 0.98, math.pi * 0.02]) {
      final end = start + sweep;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, arc);

      // Head sits on the arc end and points along the clockwise tangent.
      final p = c + Offset(math.cos(end), math.sin(end)) * r;
      final tangent = Offset(-math.sin(end), math.cos(end));
      final normal = Offset(math.cos(end), math.sin(end));
      final len = s * 0.10;
      final w = s * 0.072;
      final back = p - tangent * (s * 0.012);
      final head = Path()
        ..moveTo(p.dx + tangent.dx * len, p.dy + tangent.dy * len)
        ..lineTo(back.dx + normal.dx * w, back.dy + normal.dy * w)
        ..lineTo(back.dx - normal.dx * w, back.dy - normal.dy * w)
        ..close();
      canvas.drawPath(head, headPaint);
      canvas.drawPath(head, headEdge);
    }
  }

  /// Left half: football. Right half: cricket ball with a stitched seam.
  void _drawBall(Canvas canvas, Offset c, double r, double s) {
    final ball = Rect.fromCircle(center: c, radius: r);
    final circle = Path()..addOval(ball);

    // Soft drop shadow.
    canvas.drawCircle(
      c + Offset(0, s * 0.012),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.012),
    );

    // ── Football half ──
    canvas.save();
    canvas.clipPath(circle);
    canvas.clipRect(Rect.fromLTRB(ball.left - 1, ball.top - 1, c.dx, ball.bottom + 1));
    canvas.drawRect(ball, Paint()..color = Colors.white);
    final navy = Paint()..color = _navy;
    final seam = Paint()
      ..color = _navy
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round;
    // Centre pentagon, nudged into the left half.
    final pc = c + Offset(-r * 0.46, 0);
    final pr = r * 0.29;
    final pentagon = Path();
    final verts = <Offset>[];
    for (var i = 0; i < 5; i++) {
      final a = math.pi + i * 2 * math.pi / 5;
      final v = pc + Offset(math.cos(a), math.sin(a)) * pr;
      verts.add(v);
      i == 0 ? pentagon.moveTo(v.dx, v.dy) : pentagon.lineTo(v.dx, v.dy);
    }
    pentagon.close();
    canvas.drawPath(pentagon, navy);
    // Seams to the rim and partial pentagons on the edge.
    for (var i = 0; i < 5; i++) {
      final a = math.pi + i * 2 * math.pi / 5;
      final dir = Offset(math.cos(a), math.sin(a));
      final rimPoint = pc + dir * (r * 0.7);
      canvas.drawLine(verts[i], rimPoint, seam);
      // Partial panels only where they land inside the football half.
      final patch = pc + dir * (r * 0.82);
      if (patch.dx < c.dx - r * 0.12) canvas.drawCircle(patch, r * 0.2, navy);
    }
    canvas.restore();

    // ── Cricket half ──
    canvas.save();
    canvas.clipPath(circle);
    canvas.clipRect(Rect.fromLTRB(c.dx, ball.top - 1, ball.right + 1, ball.bottom + 1));
    canvas.drawRect(
      ball,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.3, -0.4),
          radius: 0.9,
          colors: [Color(0xFFF04A57), _cricketRed, Color(0xFFB81F2C)],
        ).createShader(ball),
    );
    // Seam: two parallel curves with stitches.
    final seamPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.011
      ..strokeCap = StrokeCap.round;
    for (final dx in [-r * 0.06, r * 0.06]) {
      final x = c.dx + r * 0.42 + dx;
      final path = Path()
        ..moveTo(x - r * 0.12, ball.top)
        ..quadraticBezierTo(x + r * 0.18, c.dy, x - r * 0.12, ball.bottom);
      canvas.drawPath(path, seamPaint);
    }
    final stitch = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = s * 0.008
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < 8; i++) {
      final t = i / 8;
      final y = ball.top + (ball.bottom - ball.top) * t;
      // Position on the curve (approx.) for the stitch centre.
      final bow = 4 * t * (1 - t);
      final x = c.dx + r * 0.42 - r * 0.12 + r * 0.30 * bow * 0.5 * 2;
      canvas.drawLine(Offset(x - r * 0.14, y - r * 0.03), Offset(x - r * 0.08, y + r * 0.03), stitch);
      canvas.drawLine(Offset(x + r * 0.08, y - r * 0.03), Offset(x + r * 0.14, y + r * 0.03), stitch);
    }
    canvas.restore();

    // Divider + rim.
    canvas.drawLine(
      Offset(c.dx, ball.top),
      Offset(c.dx, ball.bottom),
      Paint()
        ..color = _navy.withValues(alpha: 0.85)
        ..strokeWidth = s * 0.01,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.016,
    );
  }

  @override
  bool shouldRepaint(covariant AppLogoPainter old) =>
      old.background != background || old.rounded != rounded;
}

/// Logo + wordmark, for the splash screen.
class AppWordmark extends StatelessWidget {
  final double logoSize;
  final Color color;
  const AppWordmark({super.key, this.logoSize = 96, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(logoSize * 0.23),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: AppLogo(size: logoSize),
        ),
        SizedBox(height: logoSize * 0.28),
        Text(
          AppBrand.name,
          style: AppFonts.heading(
            logoSize * 0.36,
            weight: FontWeight.w700,
            color: color,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}
