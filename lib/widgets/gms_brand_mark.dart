import 'package:flutter/material.dart';

import '../core/theme/otp_dark_theme.dart';

/// Animated HEG brand mark using the official `assets/heg logo.jpg`.
/// The logo splits along a smooth S-curve whose two halves glide together as
/// [join] progresses (0→1), then reveals the wordmark as [word] unfolds (0→1).
class GmsBrandMark extends StatelessWidget {
  const GmsBrandMark({
    super.key,
    this.join = kAlwaysCompleteAnimation,
    this.word = kAlwaysCompleteAnimation,
    this.label = 'HEG · GMS',
  });

  static const double markSize = 34.0;
  static const String assetPath = 'assets/heg logo.jpg';

  /// 0→1 as the two halves of the logo slide together.
  final Animation<double> join;

  /// 0→1 as the wordmark unfolds beside the logo.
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
          AnimatedBuilder(
            animation: join,
            builder: (context, _) {
              final p = join.value.clamp(0.0, 1.0);
              if (p <= 0.0) {
                return const SizedBox.square(dimension: markSize);
              }
              if (p >= 0.999) {
                return _buildLogoBox(markSize);
              }

              final awayUpper = (1 - p) * markSize * 1.45;
              final awayLower = -(1 - p) * markSize * 1.45;

              return SizedBox.square(
                dimension: markSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Upper half sliding in from upper-right
                    Transform.translate(
                      offset: Offset(awayUpper, -awayUpper * 0.42),
                      child: Opacity(
                        opacity: p,
                        child: ClipPath(
                          clipper: const _SCurveHalfClipper(upper: true),
                          child: _buildLogoBox(markSize),
                        ),
                      ),
                    ),
                    // Lower half sliding in from lower-left
                    Transform.translate(
                      offset: Offset(awayLower, -awayLower * 0.42),
                      child: Opacity(
                        opacity: p,
                        child: ClipPath(
                          clipper: const _SCurveHalfClipper(upper: false),
                          child: _buildLogoBox(markSize),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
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

  Widget _buildLogoBox(double size) {
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

class _SCurveHalfClipper extends CustomClipper<Path> {
  const _SCurveHalfClipper({required this.upper});

  final bool upper;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h / 2;
    const overlap = 0.4; // subtle overlap avoids hairline flicker mid-animation
    final y = upper ? mid + overlap : mid - overlap;
    final far = upper ? -h : 2 * h;

    return Path()
      ..moveTo(0, y + w * 0.16)
      ..cubicTo(w * 0.5, y + w * 0.30, w * 0.5, y - w * 0.30, w, y - w * 0.16)
      ..lineTo(w, far)
      ..lineTo(0, far)
      ..close();
  }

  @override
  bool shouldReclip(_SCurveHalfClipper oldClipper) => oldClipper.upper != upper;
}
