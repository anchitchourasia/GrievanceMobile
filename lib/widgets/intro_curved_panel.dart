import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Soft S-curve clipper matching the split-disc logo angle, adapted from
/// `E:\GS\login_app`'s `SheetClipper`.
class IntroSheetClipper extends CustomClipper<Path> {
  IntroSheetClipper({required this.open, this.overhang = 32})
    : super(reclip: open);

  /// 1 when below screen, 0 when settled in place.
  final Animation<double> open;
  final double overhang;

  static const double sway = 22.0;
  static const double _bend = 70.0;
  static const double _lead = 44.0;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final y = overhang;
    final swell = math.sin(math.pi * open.value.clamp(0.0, 1.0));
    final lift = -swell * _bend * 4 / 3;
    final lead = swell * _lead;

    return Path()
      ..moveTo(0, y + sway)
      ..cubicTo(
        w * 0.44,
        y + sway + lift,
        w * 0.50,
        y - sway + lift + lead * 0.5,
        w,
        y - sway + lead,
      )
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(IntroSheetClipper old) =>
      old.open != open || old.overhang != overhang;
}

/// Curved bottom sheet with staggered colored ribbon trails behind it during
/// entrance motion.
class IntroTrailingPanel extends StatelessWidget {
  const IntroTrailingPanel({
    super.key,
    required this.motions,
    required this.trails,
    required this.child,
    this.overhang = 32,
  });

  /// Motions for the main panel first, then each trailing ribbon.
  final List<Animation<double>> motions;
  final List<Gradient> trails;
  final Widget child;
  final double overhang;

  @override
  Widget build(BuildContext context) {
    final slide = Tween<Offset>(begin: const Offset(0, 1.08), end: Offset.zero);

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        for (var i = trails.length; i >= 0; i--)
          SlideTransition(
            position: motions[i].drive(slide),
            child: Transform.translate(
              offset: Offset(0, i == 0 ? 0 : 1.5),
              child: ClipPath(
                clipper: IntroSheetClipper(
                  open: motions[i].drive(Tween<double>(begin: 1, end: 0)),
                  overhang: overhang,
                ),
                child: i == 0
                    ? child
                    : DecoratedBox(
                        decoration: BoxDecoration(gradient: trails[i - 1]),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}
