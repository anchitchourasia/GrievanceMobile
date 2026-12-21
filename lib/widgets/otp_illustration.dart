import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/otp_dark_theme.dart';

/// Custom-painted OTP illustration:
/// - Large yellow circle backdrop
/// - Crisp white smartphone outline in front
/// - Dark maroon speech bubble overlapping top-right with three yellow "***"
///   that gently pops/scales in a continuous loop.
class OtpIllustration extends StatefulWidget {
  const OtpIllustration({super.key, this.size = 160});

  final double size;

  @override
  State<OtpIllustration> createState() => _OtpIllustrationState();
}

class _OtpIllustrationState extends State<OtpIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bubbleScale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _bubbleScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.90,
          end: 1.07,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.07,
          end: 0.96,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.96,
          end: 1.00,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _OtpIllustrationPainter(
              bubbleScale: _bubbleScale.value,
              dotPulse: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _OtpIllustrationPainter extends CustomPainter {
  const _OtpIllustrationPainter({
    required this.bubbleScale,
    required this.dotPulse,
  });

  final double bubbleScale;
  final double dotPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final circleRadius = size.width * 0.41;

    // Soft outer halo
    final haloPaint = Paint()
      ..color = OtpDarkColors.accentYellow.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, circleRadius + 10, haloPaint);

    // Main yellow circle
    final circlePaint = Paint()
      ..color = OtpDarkColors.accentYellow
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, circleRadius, circlePaint);

    // White smartphone outline in front
    final phoneW = size.width * 0.34;
    final phoneH = size.height * 0.56;
    final phoneRect = Rect.fromCenter(
      center: Offset(center.dx - 4, center.dy + 2),
      width: phoneW,
      height: phoneH,
    );
    final phoneRRect = RRect.fromRectAndRadius(
      phoneRect,
      const Radius.circular(11),
    );

    // Dark inner phone screen for crisp contrast over yellow
    canvas.drawRRect(phoneRRect, Paint()..color = OtpDarkColors.background);
    canvas.drawRRect(
      phoneRRect,
      Paint()
        ..color = OtpDarkColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    // Speaker notch
    final notchPaint = Paint()
      ..color = OtpDarkColors.textPrimary
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(phoneRect.center.dx - 9, phoneRect.top + 9),
      Offset(phoneRect.center.dx + 9, phoneRect.top + 9),
      notchPaint,
    );

    // Home indicator dot
    canvas.drawCircle(
      Offset(phoneRect.center.dx, phoneRect.bottom - 9),
      2.6,
      Paint()..color = OtpDarkColors.textPrimary,
    );

    // Subtle message lines inside phone
    final linePaint = Paint()
      ..color = OtpDarkColors.textPrimary.withValues(alpha: 0.35)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(phoneRect.left + 10, phoneRect.center.dy - 4),
      Offset(phoneRect.right - 10, phoneRect.center.dy - 4),
      linePaint,
    );
    canvas.drawLine(
      Offset(phoneRect.left + 10, phoneRect.center.dy + 6),
      Offset(phoneRect.right - 18, phoneRect.center.dy + 6),
      linePaint,
    );

    // Dark maroon speech bubble overlapping top-right
    final bubbleAnchor = Offset(
      center.dx + circleRadius * 0.62,
      center.dy - circleRadius * 0.56,
    );
    canvas.save();
    canvas.translate(bubbleAnchor.dx, bubbleAnchor.dy);
    canvas.scale(bubbleScale);

    final bubbleW = size.width * 0.42;
    final bubbleH = size.height * 0.24;
    final bubbleRect = Rect.fromCenter(
      center: Offset.zero,
      width: bubbleW,
      height: bubbleH,
    );
    final bubbleRRect = RRect.fromRectAndRadius(
      bubbleRect,
      const Radius.circular(14),
    );

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawRRect(bubbleRRect.shift(const Offset(0, 3)), shadowPaint);

    final bubblePaint = Paint()
      ..color = OtpDarkColors.speechMaroon
      ..style = PaintingStyle.fill;
    canvas.drawRRect(bubbleRRect, bubblePaint);

    // Bubble tail pointing toward phone
    final tail = Path()
      ..moveTo(-bubbleW * 0.26, bubbleH * 0.45)
      ..lineTo(-bubbleW * 0.42, bubbleH * 0.78)
      ..lineTo(-bubbleW * 0.04, bubbleH * 0.48)
      ..close();
    canvas.drawPath(tail, bubblePaint);

    // Subtle maroon/white outline for definition
    canvas.drawRRect(
      bubbleRRect,
      Paint()
        ..color = OtpDarkColors.accentYellow.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Three yellow asterisks "***"
    final starSpacing = bubbleW * 0.24;
    for (var i = -1; i <= 1; i++) {
      final pulse = 0.85 + 0.15 * math.sin((dotPulse * math.pi * 2) - i * 0.9);
      _drawAsterisk(
        canvas,
        Offset(i * starSpacing, 0),
        radius: 6.0 * pulse,
        color: OtpDarkColors.accentYellow,
      );
    }

    canvas.restore();
  }

  void _drawAsterisk(
    Canvas canvas,
    Offset center, {
    required double radius,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final angle = (i * math.pi / 3) - math.pi / 2;
      final dx = math.cos(angle) * radius;
      final dy = math.sin(angle) * radius;
      canvas.drawLine(
        Offset(center.dx - dx, center.dy - dy),
        Offset(center.dx + dx, center.dy + dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OtpIllustrationPainter oldDelegate) {
    return oldDelegate.bubbleScale != bubbleScale ||
        oldDelegate.dotPulse != dotPulse;
  }
}
