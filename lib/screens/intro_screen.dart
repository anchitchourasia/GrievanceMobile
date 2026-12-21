import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/otp_dark_theme.dart';
import '../l10n/app_localizations.dart';
import '../widgets/gms_brand_mark.dart';
import '../widgets/intro_curved_panel.dart';
import '../widgets/intro_silk.dart';
import '../widgets/language_toggle_pill.dart';

/// Animated intro / landing screen inspired by `E:\GS\login_app`, tailored to
/// the GMS Mobile dark-theme OTP login flow.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final AnimationController _surge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final AnimationController _pull = AnimationController.unbounded(
    vsync: this,
  );

  double _pullAt = 0.5;
  bool _started = false;

  late final Animation<double> _mark = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.04, 0.34, curve: Curves.easeOutQuart),
  );
  late final Animation<double> _word = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.18, 0.42, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _silkRise = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.42, 1.0, curve: Curves.linear),
  );
  late final Animation<double> _logoMove = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.46, 0.86, curve: Curves.easeInOutCubic),
  );
  late final List<Animation<double>> _panelMotions = [
    for (var i = 0; i <= 2; i++)
      CurvedAnimation(
        parent: _intro,
        curve: Interval(
          0.56 - 0.02 * i,
          1.0 - 0.02 * i,
          curve: Curves.easeInOutCubic,
        ),
      ),
  ];
  late final Animation<double> _heroFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.66, 0.96, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _contentFade = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.74, 1.0, curve: Curves.easeOutCubic),
  );

  late final IntroSilkMotion _silkMotion = IntroSilkMotion(
    idle: _idle,
    rise: _silkRise,
    surge: _surge,
    pull: _pull,
    pullAt: () => _pullAt,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _idle.stop();
      if (!_started) {
        _started = true;
        _intro.value = 1.0;
      }
    } else {
      if (!_idle.isAnimating) _idle.repeat();
      if (!_started) {
        _started = true;
        _intro.forward();
      }
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _idle.dispose();
    _surge.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details, double width) {
    _pullAt = (details.localPosition.dx / width).clamp(0.0, 1.0);
    _pull.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _pull.value = (_pull.value + details.delta.dy * 0.7).clamp(-60.0, 60.0);
  }

  void _onDragEnd(DragEndDetails details) {
    _pull.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 180, damping: 18),
        _pull.value,
        0,
        details.primaryVelocity ?? 0,
      ),
    );
  }

  void _getStarted() {
    _surge.forward(from: 0);
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final l10n = AppLocalizations.of(context);
    final silkDrapeHeight = (size.height * 0.62).clamp(320.0, 560.0);
    final panelHeight = (size.height * 0.48).clamp(340.0, 440.0);

    return Theme(
      data: OtpDarkTheme.themeData,
      child: Scaffold(
        backgroundColor: OtpDarkColors.background,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: (d) => _onDragStart(d, size.width),
          onVerticalDragUpdate: _onDragUpdate,
          onVerticalDragEnd: _onDragEnd,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Flowing dark & gold silk backdrop
              IntroSilk(
                folds: gmsIntroFolds,
                drapeHeight: silkDrapeHeight,
                motion: _silkMotion,
                ground: OtpDarkColors.background,
              ),

              // Subtle top-down vignette so white hero copy always pops cleanly
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.35, 0.65],
                      colors: [
                        OtpDarkColors.background.withValues(alpha: 0.55),
                        Colors.transparent,
                        OtpDarkColors.background.withValues(alpha: 0.25),
                      ],
                    ),
                  ),
                ),
              ),

              // Layer 2: Animated split-disc brand mark gliding to top-left corner
              AnimatedBuilder(
                animation: _logoMove,
                builder: (context, child) {
                  final t = _logoMove.value;
                  final align = Alignment.lerp(
                    const Alignment(0.0, -0.04),
                    Alignment.topLeft,
                    t,
                  )!;
                  final topPad = padding.top + 18 * t;
                  final leftPad = 24.0 * t;
                  return Align(
                    alignment: align,
                    child: Padding(
                      padding: EdgeInsets.only(top: topPad, left: leftPad),
                      child: child,
                    ),
                  );
                },
                child: Hero(
                  tag: 'gms_brand_mark',
                  child: Material(
                    color: Colors.transparent,
                    child: GmsBrandMark(
                      join: _mark,
                      word: _word,
                      label: 'HEG · GMS',
                    ),
                  ),
                ),
              ),

              // Layer 2b: Language toggle in top-right corner
              Positioned(
                top: padding.top + 12,
                right: OtpDarkSpacing.horizontalPadding,
                child: const LanguageTogglePill(darkSurface: true),
              ),

              // Layer 3: Hero heading & subtitle over the silk canvas
              Positioned(
                left: OtpDarkSpacing.horizontalPadding,
                right: OtpDarkSpacing.horizontalPadding,
                bottom: panelHeight + 18,
                child: FadeTransition(
                  opacity: _heroFade,
                  child: SlideTransition(
                    position: _heroFade.drive(
                      Tween<Offset>(
                        begin: const Offset(0, 0.16),
                        end: Offset.zero,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: OtpDarkColors.background.withValues(
                              alpha: 0.55,
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: OtpDarkColors.accentYellow.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Text(
                            l10n.introBadge,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: OtpDarkColors.accentYellow,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.introHeadline,
                          style: const TextStyle(
                            fontSize: 38,
                            height: 1.06,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -0.7,
                            color: OtpDarkColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.introSubtitle,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.4,
                            fontWeight: FontWeight.w400,
                            color: OtpDarkColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Layer 4: Curved dark bottom panel with gold trailing ribbons
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: panelHeight,
                  width: double.infinity,
                  child: IntroTrailingPanel(
                    motions: _panelMotions,
                    trails: const [
                      LinearGradient(
                        colors: [
                          OtpDarkColors.accentYellow,
                          OtpDarkColors.textPrimary,
                        ],
                      ),
                      LinearGradient(
                        colors: [
                          OtpDarkColors.surfaceElevated,
                          OtpDarkColors.surface,
                        ],
                      ),
                    ],
                    child: Container(
                      color: OtpDarkColors.backgroundEnd,
                      padding: EdgeInsets.fromLTRB(
                        OtpDarkSpacing.horizontalPadding,
                        56,
                        OtpDarkSpacing.horizontalPadding,
                        padding.bottom + 20,
                      ),
                      child: FadeTransition(
                        opacity: _contentFade,
                        child: SlideTransition(
                          position: _contentFade.drive(
                            Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _FeatureItem(
                                icon: Icons.visibility_off_outlined,
                                title: l10n.introFeature1Title,
                                subtitle: l10n.introFeature1Subtitle,
                              ),
                              const SizedBox(height: 16),
                              _FeatureItem(
                                icon: Icons.mic_none_rounded,
                                title: l10n.introFeature2Title,
                                subtitle: l10n.introFeature2Subtitle,
                              ),
                              const SizedBox(height: 16),
                              _FeatureItem(
                                icon: Icons.bolt_outlined,
                                title: l10n.introFeature3Title,
                                subtitle: l10n.introFeature3Subtitle,
                              ),
                              const Spacer(),
                              SizedBox(
                                width: double.infinity,
                                height: OtpDarkSpacing.buttonHeight,
                                child: ElevatedButton(
                                  onPressed: _getStarted,
                                  style: ButtonStyle(
                                    backgroundColor:
                                        WidgetStateProperty.resolveWith((
                                          states,
                                        ) {
                                          if (states.contains(
                                            WidgetState.pressed,
                                          )) {
                                            return OtpDarkColors
                                                .buttonGoldPressed;
                                          }
                                          return OtpDarkColors.buttonGold;
                                        }),
                                    foregroundColor: WidgetStateProperty.all(
                                      OtpDarkColors.textDark,
                                    ),
                                    elevation: WidgetStateProperty.all(0),
                                    shape: WidgetStateProperty.all(
                                      const StadiumBorder(),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        l10n.getStarted,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 19,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Protected by passwordless OTP verification',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: OtpDarkColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: OtpDarkColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OtpDarkColors.borderSubtle),
          ),
          child: Icon(icon, size: 20, color: OtpDarkColors.accentYellow),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: OtpDarkColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: OtpDarkColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
