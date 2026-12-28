import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/app_logo.dart';

/// The opening animation, over the app while it loads.
///
/// A paper plane flies a dotted route and lands as the logo's pin. The things a
/// trip costs pop out around it, the name bounces in, and the app opens through
/// the pin. A tap skips it. With "reduce motion" on, the logo is only shown.
class Intro extends StatefulWidget {
  const Intro({required this.child, super.key});

  final Widget child;

  static const length = Duration(milliseconds: 3000);
  static const stillLength = Duration(milliseconds: 700);
  static const slogan = 'Split the trip, not the friendship.';

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  /// Where the app starts to show through.
  static const _opening = 0.84;

  late final _time = AnimationController(vsync: this, duration: Intro.length)
    ..addStatusListener((status) {
      if (status.isCompleted) _finish();
    });
  Timer? _still;
  bool _started = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = _opening;
      _still = Timer(Intro.stillLength, _finish);
    } else {
      _time.forward();
    }
  }

  void _finish() {
    if (mounted) setState(() => _done = true);
  }

  void _skip() {
    if (_still != null) return _finish();
    if (_time.value < _opening) _time.forward(from: _opening);
  }

  @override
  void dispose() {
    _still?.cancel();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    // The app keeps its state when the animation is taken away.
    children: [
      KeyedSubtree(key: const ValueKey('app'), child: widget.child),
      if (!_done)
        Positioned.fill(
          child: BlockSemantics(
            child: Semantics(
              label: 'TripLedger',
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _skip,
                  child: AnnotatedRegion(
                    value: SystemUiOverlayStyle.light,
                    child: AnimatedBuilder(
                      animation: _time,
                      builder: (context, _) => _Scene(_time.value, _opening),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _Scene extends StatelessWidget {
  const _Scene(this.time, this.opening);

  final double time;
  final double opening;

  static const _logo = 132.0;

  static const _costs = [
    (Icons.hotel, BrandColors.sky),
    (Icons.restaurant, BrandColors.coral),
    (Icons.local_gas_station, BrandColors.mint),
    (Icons.confirmation_number, BrandColors.violet),
    (Icons.local_cafe, BrandColors.amber),
    (Icons.photo_camera, BrandColors.pink),
  ];

  /// Progress from 0 to 1 between two moments.
  double _part(double from, double to, [Curve curve = Curves.linear]) =>
      curve.transform(((time - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = box.biggest;
      final centre = Offset(size.width / 2, size.height * 0.4);
      final scene = ColoredBox(
        color: BrandColors.night,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _FlightPainter(
                  centre: centre,
                  flight: _part(0, 0.3, Curves.easeInOut),
                  trail: 1 - _part(0.34, 0.5),
                  ripple: _part(0.3, 0.55, Curves.easeOut),
                ),
              ),
            ),
            for (final (i, (icon, color)) in _costs.indexed)
              _cost(i, icon, color, centre, size),
            _pin(centre),
            _words(centre, size),
          ],
        ),
      );
      final open = _part(opening, 1, Curves.easeInCubic);
      return open == 0
          ? scene
          : ClipPath(
              clipper: _Opening(centre, open * size.longestSide * 1.1),
              child: scene,
            );
    },
  );

  Widget _pin(Offset centre) {
    final land = _part(0.28, 0.5, Curves.elasticOut);
    final shown = _part(0.28, 0.31);
    return Positioned(
      left: centre.dx - _logo / 2,
      top: centre.dy - _logo / 2 - 70 * (1 - _part(0.28, 0.36, Curves.easeIn)),
      child: Opacity(
        opacity: shown,
        child: Transform.scale(
          scale: 0.4 + 0.6 * land,
          alignment: const Alignment(0, 0.74),
          child: const CustomPaint(
            size: Size.square(_logo),
            painter: LogoPainter(tile: false, route: false),
          ),
        ),
      ),
    );
  }

  Widget _cost(int i, IconData icon, Color color, Offset centre, Size size) {
    const bubble = 52.0;
    final start = 0.38 + i * 0.022;
    final out = _part(start, start + 0.16, Curves.easeOutBack);
    // They keep drifting round the pin, so nothing stands still.
    final angle = -math.pi / 2 + (i + 0.5) * math.pi / 3 + 0.5 * _part(0.38, 1);
    final reach = math.min(size.width * 0.36, 150.0) * out;
    final at = centre + Offset(math.cos(angle), math.sin(angle)) * reach;
    return Positioned(
      left: at.dx - bubble / 2,
      top: at.dy - bubble / 2,
      child: Transform.rotate(
        angle: (1 - out) * -1.5,
        child: Transform.scale(
          scale: out.clamp(0.0, 1.2),
          child: Container(
            width: bubble,
            height: bubble,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: BrandColors.night, size: AppSize.iconLg),
          ),
        ),
      ),
    );
  }

  Widget _words(Offset centre, Size size) {
    const name = 'TripLedger';
    final slogan = _part(0.64, 0.74, Curves.easeOut);
    return Positioned(
      left: AppSpace.xl,
      right: AppSpace.xl,
      top: centre.dy + math.min(size.width * 0.36, 150.0) + 56,
      child: MediaQuery.withNoTextScaling(
        child: DefaultTextStyle(
          style: AppText.bodyMd.copyWith(color: const Color(0xFFD4E3FF)),
          textAlign: TextAlign.center,
          child: Column(
            spacing: AppSpace.sm,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < name.length; i++) _letter(name[i], i),
                ],
              ),
              Opacity(
                opacity: slogan,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - slogan)),
                  child: const Text(Intro.slogan),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _letter(String letter, int i) {
    final start = 0.48 + i * 0.014;
    final up = _part(start, start + 0.12, Curves.easeOutBack);
    return Opacity(
      opacity: _part(start, start + 0.05),
      child: Transform.translate(
        offset: Offset(0, 36 * (1 - up)),
        child: Text(
          letter,
          style: AppText.display.copyWith(
            fontSize: 42,
            color: i < 4 ? BrandColors.amber : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// The dotted route, the paper plane on it, and rings where it lands.
class _FlightPainter extends CustomPainter {
  const _FlightPainter({
    required this.centre,
    required this.flight,
    required this.trail,
    required this.ripple,
  });

  final Offset centre;
  final double flight;
  final double trail;
  final double ripple;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    final metric =
        (Path()
              ..moveTo(-40, h * 0.8)
              ..cubicTo(w * 0.4, h * 0.95, w * 1.15, h * 0.62, w * 0.8, h * 0.3)
              ..cubicTo(
                w * 0.62,
                h * 0.1,
                w * 0.2,
                h * 0.14,
                centre.dx,
                centre.dy,
              ))
            .computeMetrics()
            .single;
    final flown = metric.length * flight;

    if (trail > 0) {
      final dot = Paint()..color = Colors.white.withValues(alpha: 0.55 * trail);
      for (var at = 0.0; at < flown - 24; at += 16) {
        canvas.drawCircle(metric.getTangentForOffset(at)!.position, 2.5, dot);
      }
    }

    if (ripple > 0 && ripple < 1) {
      for (final (delay, reach) in [(0.0, 190.0), (0.25, 130.0)]) {
        final p = ((ripple - delay) / (1 - delay)).clamp(0.0, 1.0);
        canvas.drawCircle(
          centre + const Offset(0, 48),
          reach * p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * (1 - p)
            ..color = BrandColors.amber.withValues(alpha: 0.7 * (1 - p)),
        );
      }
    }

    if (flight > 0 && flight < 1) {
      final tangent = metric.getTangentForOffset(flown)!;
      canvas
        ..save()
        ..translate(tangent.position.dx, tangent.position.dy)
        ..rotate(math.atan2(tangent.vector.dy, tangent.vector.dx))
        ..drawPath(
          Path()
            ..moveTo(24, 0)
            ..lineTo(-18, -16)
            ..lineTo(-9, 0)
            ..lineTo(-18, 16)
            ..close(),
          Paint()..color = Colors.white,
        )
        ..drawPath(
          Path()
            ..moveTo(24, 0)
            ..lineTo(-9, 0)
            ..lineTo(-18, 16)
            ..close(),
          Paint()..color = BrandColors.sky,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_FlightPainter old) =>
      old.flight != flight ||
      old.trail != trail ||
      old.ripple != ripple ||
      old.centre != centre;
}

/// Everything except a circle, so the app shows through it.
class _Opening extends CustomClipper<Path> {
  const _Opening(this.centre, this.radius);

  final Offset centre;
  final double radius;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(Rect.fromCircle(center: centre, radius: radius));

  @override
  bool shouldReclip(_Opening old) =>
      old.radius != radius || old.centre != centre;
}
