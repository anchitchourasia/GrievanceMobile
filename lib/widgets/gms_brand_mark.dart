import 'package:flutter/widgets.dart';

import '../core/theme/otp_dark_theme.dart';

/// Split-disc GMS brand mark inspired by `E:\GS\login_app`'s `BrandMark`.
/// The two halves slide together along the S-curve and reveal the wordmark.
class GmsBrandMark extends StatelessWidget {
  const GmsBrandMark({
    super.key,
    this.join = kAlwaysCompleteAnimation,
    this.word = kAlwaysCompleteAnimation,
    this.label = 'GMS',
  });

  static const double discSize = 32.0;

  /// 0→1 as the two halves of the disc slide together.
  final Animation<double> join;

  /// 0→1 as the wordmark unfolds beside the disc.
  final Animation<double> word;

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: const Size.square(discSize),
            painter: _GmsMarkPainter(join),
          ),
          ClipRect(
            child: SizeTransition(
              axis: Axis.horizontal,
              fixedCrossAxisSizeFactor: 1,
              axisAlignment: -1.0,
              sizeFactor: word,
              child: FadeTransition(
                opacity: word,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: OtpDarkColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GmsMarkPainter extends CustomPainter {
  _GmsMarkPainter(this.join) : super(repaint: join);

  final Animation<double> join;

  @override
  void paint(Canvas canvas, Size size) {
    final p = join.value.clamp(0.0, 1.0);
    if (p == 0) return;

    final disc = Path()..addOval(Offset.zero & size);
    final w = size.width;
    final mid = size.height / 2;
    const gap = 1.4;

    Path half({required bool upper}) {
      final y = upper ? mid - gap : mid + gap;
      final far = upper ? -w : 2 * w;
      return Path()
        ..moveTo(0, y + w * 0.16)
        ..cubicTo(w * 0.5, y + w * 0.30, w * 0.5, y - w * 0.30, w, y - w * 0.16)
        ..lineTo(w, far)
        ..lineTo(0, far)
        ..close();
    }

    void draw({required bool upper, required Paint paint}) {
      final away = (1 - p) * w * 1.5 * (upper ? 1 : -1);
      canvas.save();
      canvas.translate(away, -away * 0.42);
      canvas.drawPath(
        Path.combine(PathOperation.intersect, disc, half(upper: upper)),
        paint..color = paint.color.withValues(alpha: p),
      );
      canvas.restore();
    }

    draw(upper: true, paint: Paint()..color = OtpDarkColors.textPrimary);
    draw(
      upper: false,
      paint: Paint()
        ..shader = const LinearGradient(
          colors: [OtpDarkColors.accentYellow, OtpDarkColors.textPrimary],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_GmsMarkPainter old) => old.join != join;
}
