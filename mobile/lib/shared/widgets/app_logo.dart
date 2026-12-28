import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';

/// Colours of the logo and the opening animation. They are the same in both
/// themes.
abstract final class BrandColors {
  /// Also set in the iOS and Android launch screens, which come first.
  static const night = Color(0xFF0F2744);
  static const blue = Color(0xFF2F6BFF);
  static const amber = Color(0xFFFFC145);
  static const coral = Color(0xFFFF7A66);
  static const mint = Color(0xFF3DDC97);
  static const violet = Color(0xFFB79CFF);
  static const sky = Color(0xFF63C7FF);
  static const pink = Color(0xFFFF8FC7);
}

/// The TripLedger mark: a place on a route, with a rupee in it.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = AppSize.logo, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: CustomPaint(size: Size.square(size), painter: const LogoPainter()),
    ),
  );
}

/// Fills a square. [tile] draws the blue background too.
class LogoPainter extends CustomPainter {
  const LogoPainter({this.tile = true, this.route = true, this.mark = true});

  final bool tile;
  final bool route;
  final bool mark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width, size.height);
    const unit = Rect.fromLTWH(0, 0, 1, 1);
    if (tile) {
      canvas.drawRect(
        unit,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [BrandColors.blue, BrandColors.night],
          ).createShader(unit),
      );
    }
    if (route) {
      final dots = Paint()..color = const Color(0xB3FFFFFF);
      for (final (x, y) in [
        (0.14, 0.76),
        (0.27, 0.85),
        (0.73, 0.85),
        (0.86, 0.76),
      ]) {
        canvas.drawCircle(Offset(x, y), 0.032, dots);
      }
    }
    if (mark) {
      _pin(canvas);
      _rupee(canvas);
    }
    canvas.restore();
  }

  static const _centre = Offset(0.5, 0.42);

  void _pin(Canvas canvas) {
    const radius = 0.27;
    const tip = Offset(0.5, 0.87);
    // Where a line from the tip just touches the circle.
    final open = math.acos(radius / (tip.dy - _centre.dy));
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..arcTo(
        Rect.fromCircle(center: _centre, radius: radius),
        math.pi / 2 + open,
        2 * math.pi - 2 * open,
        false,
      )
      ..close();
    final paint = Paint()..color = BrandColors.amber;
    canvas
      ..drawPath(path, paint)
      // Rounds the tip.
      ..drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.05
          ..strokeJoin = StrokeJoin.round,
      );
  }

  void _rupee(Canvas canvas) {
    const s = 0.155;
    Offset at(double x, double y) => _centre + Offset(x * s, y * s);
    final path = Path()
      ..moveTo(at(-0.7, -0.95).dx, at(0, -0.95).dy)
      ..lineTo(at(0.75, 0).dx, at(0, -0.95).dy)
      ..moveTo(at(-0.7, 0).dx, at(0, -0.4).dy)
      ..lineTo(at(0.75, 0).dx, at(0, -0.4).dy)
      ..moveTo(at(-0.7, 0).dx, at(0, -0.95).dy)
      ..lineTo(at(-0.15, 0).dx, at(0, -0.95).dy)
      ..arcToPoint(at(-0.15, 0.15), radius: const Radius.circular(0.55 * s))
      ..lineTo(at(-0.7, 0).dx, at(0, 0.15).dy)
      ..lineTo(at(0.4, 0).dx, at(0, 1.05).dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = BrandColors.night
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.044
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.tile != tile || old.route != route || old.mark != mark;
}
