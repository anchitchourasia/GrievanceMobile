import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/otp_dark_theme.dart';

/// 5-stage success animation (~1.5s) shown over the blurred Confirmation screen:
/// 1. Yellow circle appears with a small dark center dot.
/// 2. Morphs into a yellow padlock body with white closed shackle & black keyhole.
/// 3. Small white "Verified" label fades in below.
/// 4. Shackle opens/detaches and rotates slightly.
/// 5. Morphs into a yellow circle with dark checkmark and sparkle dots around it.
class VerifiedAnimation extends StatefulWidget {
  const VerifiedAnimation({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<VerifiedAnimation> createState() => _VerifiedAnimationState();
}

class _VerifiedAnimationState extends State<VerifiedAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _failsafeTimer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: OtpDarkDurations.successAnimation,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishOnce();
      }
    });
    _controller.forward();
    // Failsafe so navigation never stalls on the padlock frame if Android
    // drops frames or throttles the ticker during keyboard dismissal.
    _failsafeTimer = Timer(
      OtpDarkDurations.successAnimation + const Duration(milliseconds: 250),
      _finishOnce,
    );
  }

  void _finishOnce() {
    if (_completed || !mounted) return;
    _completed = true;
    _failsafeTimer?.cancel();
    widget.onCompleted();
  }

  @override
  void dispose() {
    _failsafeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AbsorbPointer(
        absorbing: true,
        child: SizedBox.expand(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              color: OtpDarkColors.backdropScrim,
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  final labelOpacity = ((t - 0.30) / 0.18).clamp(0.0, 1.0);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CustomPaint(
                          painter: _VerifiedMorphPainter(progress: t),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Opacity(
                        opacity: labelOpacity,
                        child: const Text(
                          'Verified',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: OtpDarkColors.textPrimary,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerifiedMorphPainter extends CustomPainter {
  const _VerifiedMorphPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Stage timings (0.0 -> 1.0 over 1.5s)
    // 0.00 - 0.22: yellow circle pops in with small dark center dot
    // 0.22 - 0.50: morphs into padlock (white closed shackle + black keyhole)
    // 0.50 - 0.72: shackle opens & rotates slightly
    // 0.72 - 1.00: morphs into yellow circle with dark checkmark + sparkle dots

    final yellowPaint = Paint()
      ..color = OtpDarkColors.accentYellow
      ..style = PaintingStyle.fill;

    if (progress < 0.22) {
      final p = Curves.easeOutBack
          .transform((progress / 0.22).clamp(0.0, 1.0))
          .clamp(0.0, 1.25);
      final r = (38.0 * p).clamp(0.0, 60.0);
      canvas.drawCircle(center, r, yellowPaint);
      canvas.drawCircle(
        center,
        (6.0 * p).clamp(0.0, 12.0),
        Paint()..color = OtpDarkColors.background,
      );
      return;
    }

    if (progress < 0.72) {
      final morphToLock = Curves.easeInOut.transform(
        ((progress - 0.22) / 0.20).clamp(0.0, 1.0),
      );
      final openAmount = Curves.easeOutBack.transform(
        ((progress - 0.50) / 0.20).clamp(0.0, 1.0),
      );

      final bodyW = lerpDouble(76, 62, morphToLock)!;
      final bodyH = lerpDouble(76, 50, morphToLock)!;
      final bodyRadius = lerpDouble(38, 13, morphToLock)!;
      final bodyCenter = Offset(
        center.dx,
        center.dy + lerpDouble(0, 12, morphToLock)!,
      );

      // White shackle behind body
      canvas.save();
      canvas.translate(bodyCenter.dx + 16, bodyCenter.dy - bodyH / 2 + 2);
      canvas.translate(0, -openAmount * 9.0);
      canvas.rotate(openAmount * 0.42);
      canvas.translate(-(bodyCenter.dx + 16), -(bodyCenter.dy - bodyH / 2 + 2));

      final shackleRect = Rect.fromCenter(
        center: Offset(bodyCenter.dx, bodyCenter.dy - bodyH / 2),
        width: 34,
        height: 38,
      );
      canvas.drawArc(
        shackleRect,
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = OtpDarkColors.textPrimary.withValues(alpha: morphToLock)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();

      // Padlock body
      final bodyRect = Rect.fromCenter(
        center: bodyCenter,
        width: bodyW,
        height: bodyH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bodyRect, Radius.circular(bodyRadius)),
        yellowPaint,
      );

      // Black keyhole
      final keyholePaint = Paint()..color = OtpDarkColors.background;
      canvas.drawCircle(
        Offset(bodyCenter.dx, bodyCenter.dy - 4),
        6.0,
        keyholePaint,
      );
      final slot = Path()
        ..moveTo(bodyCenter.dx - 3.2, bodyCenter.dy - 1)
        ..lineTo(bodyCenter.dx + 3.2, bodyCenter.dy - 1)
        ..lineTo(bodyCenter.dx + 4.5, bodyCenter.dy + 12)
        ..lineTo(bodyCenter.dx - 4.5, bodyCenter.dy + 12)
        ..close();
      canvas.drawPath(slot, keyholePaint);
      return;
    }

    // Final stage: yellow circle + dark checkmark + sparkles
    final finalT = ((progress - 0.72) / 0.28).clamp(0.0, 1.0);
    final circleScale = Curves.easeOutBack.transform(finalT);
    final radius = 40.0 * (0.9 + 0.1 * circleScale);

    // Subtle sparkle dots around circle
    final sparkleFade = math.sin(finalT * math.pi).clamp(0.0, 1.0);
    const sparkleCount = 8;
    for (var i = 0; i < sparkleCount; i++) {
      final angle = (i * 2 * math.pi / sparkleCount) - math.pi / 4;
      final dist = radius + 12.0 + (finalT * 12.0);
      final dotCenter = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      canvas.drawCircle(
        dotCenter,
        i.isEven ? 3.5 : 2.2,
        Paint()
          ..color =
              (i.isEven
                      ? OtpDarkColors.accentYellow
                      : OtpDarkColors.textPrimary)
                  .withValues(alpha: sparkleFade * 0.9),
      );
    }

    canvas.drawCircle(center, radius, yellowPaint);

    // Animated checkmark stroke
    final checkPath = Path()
      ..moveTo(center.dx - 16, center.dy + 2)
      ..lineTo(center.dx - 4, center.dy + 14)
      ..lineTo(center.dx + 18, center.dy - 12);

    final metric = checkPath.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * finalT);
    canvas.drawPath(
      drawn,
      Paint()
        ..color = OtpDarkColors.background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _VerifiedMorphPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
