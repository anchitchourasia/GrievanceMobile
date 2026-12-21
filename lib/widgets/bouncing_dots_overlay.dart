import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/otp_dark_theme.dart';

/// Full-screen blurred & darkened overlay showing 4 staggered bouncing dots.
///
/// Used for both "Sending code..." and "Verifying..." states. Blocks taps and
/// back navigation while visible.
class BouncingDotsOverlay extends StatefulWidget {
  const BouncingDotsOverlay({super.key, required this.label});

  final String label;

  @override
  State<BouncingDotsOverlay> createState() => _BouncingDotsOverlayState();
}

class _BouncingDotsOverlayState extends State<BouncingDotsOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: OtpDarkDurations.dotBounceLoop,
    )..repeat();
  }

  @override
  void dispose() {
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
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              color: OtpDarkColors.backdropScrim,
              alignment: Alignment.center,
              child: Semantics(
                liveRegion: true,
                label: widget.label,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 36,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(4, (index) {
                              final phase = (_controller.value - index * 0.16);
                              final wave = math.sin(phase * math.pi * 2);
                              final offsetY = -math.max(0.0, wave) * 12.0;
                              final scale = 0.88 + math.max(0.0, wave) * 0.18;
                              final isYellow = index.isEven;

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Transform.translate(
                                  offset: Offset(0, offsetY),
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        color: isYellow
                                            ? OtpDarkColors.accentYellow
                                            : OtpDarkColors.textPrimary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: OtpDarkColors.textPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
