import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Heights of one fold's upper edge at four evenly spaced control points
/// across the screen width.
typedef SilkEdge = (double, double, double, double);

/// One layer of flowing silk, filling everything below its upper curve.
class SilkFold {
  const SilkFold(this.edge, this.tint);

  /// Edge at rest, as fractions of the drape height.
  final SilkEdge edge;

  /// Top edge color and deeper bottom gradient color.
  final (Color, Color) tint;
}

/// System-palette folds (`obsidian`, `deepSlate`, `slateCharcoal`, `steelGray`,
/// `glacierCyan`, `iceMist`) inspired by `E:\GS\login_app`.
const List<SilkFold> gmsIntroFolds = [
  SilkFold((-0.6, -0.6, -0.6, -0.6), (Color(0xFF16191D), Color(0xFF111317))),
  SilkFold((0.40, 0.64, -0.16, -0.08), (Color(0xFF282E36), Color(0xFF1C1F23))),
  SilkFold((0.44, 0.70, 0.00, 0.08), (Color(0xFF343A44), Color(0xFF232830))),
  SilkFold((0.49, 0.76, 0.16, 0.24), (Color(0xFF4A5464), Color(0xFF343A44))),
  SilkFold((0.54, 0.82, 0.32, 0.40), (Color(0xFF75C2DB), Color(0xFF4A5464))),
  SilkFold((0.58, 0.87, 0.46, 0.56), (Color(0xFFCBDCE8), Color(0xFF6D727F))),
  SilkFold((0.62, 0.94, 0.60, 0.74), (Color(0xFF22272E), Color(0xFF1C1F23))),
];

/// Drives the silk animations on each frame.
class IntroSilkMotion {
  IntroSilkMotion({
    required this.idle,
    this.rise = kAlwaysCompleteAnimation,
    required this.surge,
    required this.pull,
    required this.pullAt,
  });

  /// Continuous 0→1 slow breathing loop.
  final Animation<double> idle;

  /// 0→1 staggered rise as folds enter the screen.
  final Animation<double> rise;

  /// 0→1 single horizontal wave pulse.
  final Animation<double> surge;

  /// Vertical finger drag offset in logical pixels.
  final Animation<double> pull;

  /// Horizontal anchor of the drag (0 = left edge, 1 = right edge).
  final ValueGetter<double> pullAt;

  late final Listenable frames = Listenable.merge([idle, rise, surge, pull]);
}

/// Layered flowing silk backdrop inspired by `E:\GS\login_app`.
class IntroSilk extends StatelessWidget {
  const IntroSilk({
    super.key,
    required this.folds,
    required this.drapeHeight,
    required this.motion,
    this.ground,
    this.ease = Curves.easeInOutCubic,
    this.curl = 26,
  });

  final List<SilkFold> folds;
  final double drapeHeight;
  final IntroSilkMotion motion;
  final Color? ground;
  final Curve ease;
  final double curl;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: _IntroSilkPainter(this), size: Size.infinite),
    );
  }
}

class _IntroSilkPainter extends CustomPainter {
  _IntroSilkPainter(this.silk) : super(repaint: silk.motion.frames);

  final IntroSilk silk;

  @override
  void paint(Canvas canvas, Size size) {
    if (silk.ground case final color?) {
      canvas.drawRect(Offset.zero & size, Paint()..color = color);
    }
    if (silk.motion.rise.value <= 0) return;

    for (final (i, fold) in silk.folds.indexed) {
      final (a, b, c, d) = fold.edge;
      final y = [
        for (final (k, at) in [a, b, c, d].indexed) _height(at, i, k, size),
      ];
      final third = size.width / 3;
      final path = Path()
        ..moveTo(0, y[0])
        ..cubicTo(third, y[1], third * 2, y[2], size.width, y[3])
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();

      final top = y.reduce(math.min);
      final reach = math.max(silk.drapeHeight * 0.62, y.reduce(math.max) - top);
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(size.width, top),
            Offset(size.width * 0.28, top + reach),
            [fold.tint.$1, fold.tint.$2],
          ),
      );
    }
  }

  double _height(double at, int i, int k, Size size) {
    var rest = at * silk.drapeHeight;
    final rise = silk.motion.rise.value;
    if (rise < 1) {
      final late = 0.33 * i / (silk.folds.length - 1) + 0.05 * k;
      final own = ((rise - late) / 0.52).clamp(0.0, 1.0);
      final below = size.height * (1.12 + 0.05 * i);
      rest = below + (rest - below) * silk.ease.transform(own);
      final lean = switch (k) {
        1 => -1,
        2 => 1,
        _ => 0,
      };
      rest += lean * silk.curl * math.sin(math.pi * own);
    }

    const tau = 2 * math.pi;
    final air =
        math.sin(
          tau * (silk.motion.idle.value * (2 + k % 2) + i * 0.09 + k * 0.23),
        ) *
        (4.5 + i * 1.4);

    final local = ((silk.motion.surge.value * 1.5 - 0.12 * k - 0.03 * i) / 0.95)
        .clamp(0.0, 1.0);
    final wave = math.sin(tau * local) * math.sin(math.pi * local) * 44;

    final away = k / 3 - silk.motion.pullAt();
    final held =
        silk.motion.pull.value *
        math.exp(-away * away / 0.10) *
        (0.35 + 0.11 * i);

    return rest + air - wave + held;
  }

  @override
  bool shouldRepaint(_IntroSilkPainter old) =>
      old.silk.motion != silk.motion ||
      old.silk.drapeHeight != silk.drapeHeight ||
      old.silk.folds != silk.folds ||
      old.silk.ground != silk.ground;
}
