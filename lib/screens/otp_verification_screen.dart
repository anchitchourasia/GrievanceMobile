import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/otp_dark_theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/app_providers.dart';
import '../widgets/bouncing_dots_overlay.dart';
import '../widgets/otp_illustration.dart';
import '../widgets/otp_input_row.dart';
import '../widgets/verified_animation.dart';
import 'verified_screen.dart';

/// Confirmation / 6-digit OTP verification screen.
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.displayPhoneNumber,
    required this.authIdentifier,
    required this.onStartOver,
  });

  /// Formatted phone number shown to the user (e.g. `+91 9876543210`).
  final String displayPhoneNumber;

  /// Raw identifier sent to the auth delegate (phone number or email).
  final String authIdentifier;

  /// Called when the user finishes in demo mode and taps "Start over".
  final VoidCallback onStartOver;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  OtpFlowState _flowState = OtpFlowState.idle;
  String? _errorMessage;
  bool _hasRedBorder = false;
  int _shakeToken = 0;

  Timer? _resendTimer;
  Timer? _autoSubmitTimer;
  Timer? _clearErrorBoxesTimer;
  int _secondsRemaining = OtpDarkDurations.resendSeconds.inSeconds;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _autoSubmitTimer?.cancel();
    _clearErrorBoxesTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() {
      _secondsRemaining = OtpDarkDurations.resendSeconds.inSeconds;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String _formatTimer(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _clearBoxes() {
    for (final c in _controllers) {
      c.clear();
    }
  }

  void _onCodeChanged(String code) {
    if (_errorMessage != null || _hasRedBorder) {
      _clearErrorBoxesTimer?.cancel();
      setState(() {
        _errorMessage = null;
        _hasRedBorder = false;
        if (_flowState == OtpFlowState.error) {
          _flowState = OtpFlowState.idle;
        }
      });
    }
    if (code.length < 6) {
      _autoSubmitTimer?.cancel();
    }
  }

  void _onCodeCompleted(String code) {
    if (_isSubmitting || _flowState == OtpFlowState.verifying) return;
    _autoSubmitTimer?.cancel();
    _autoSubmitTimer = Timer(OtpDarkDurations.autoSubmitDelay, () {
      if (!mounted) return;
      _verifyCode(code);
    });
  }

  Future<void> _verifyCode(String code) async {
    if (_isSubmitting || code.length != 6) return;
    FocusScope.of(context).unfocus();
    _clearErrorBoxesTimer?.cancel();

    setState(() {
      _isSubmitting = true;
      _flowState = OtpFlowState.verifying;
      _errorMessage = null;
      _hasRedBorder = false;
    });

    final delegate = ref.read(otpAuthDelegateProvider);
    final error = await delegate.verifyCode(
      phoneNumber: widget.authIdentifier,
      code: code,
    );

    if (!mounted) return;

    if (error == null) {
      setState(() {
        _isSubmitting = false;
        _flowState = OtpFlowState.success;
      });
      return;
    }

    setState(() {
      _isSubmitting = false;
      _flowState = OtpFlowState.error;
      _errorMessage = error;
      _hasRedBorder = true;
      _shakeToken++;
    });

    _clearErrorBoxesTimer = Timer(OtpDarkDurations.errorAutoClear, () {
      if (!mounted) return;
      _clearBoxes();
      setState(() {});
      _focusNodes.first.requestFocus();
    });
  }

  Future<void> _resendCode() async {
    if (_secondsRemaining > 0 || _isSubmitting) return;
    FocusScope.of(context).unfocus();
    _autoSubmitTimer?.cancel();
    _clearErrorBoxesTimer?.cancel();

    setState(() {
      _flowState = OtpFlowState.sending;
      _errorMessage = null;
      _hasRedBorder = false;
    });

    final delegate = ref.read(otpAuthDelegateProvider);
    final error = await delegate.sendCode(phoneNumber: widget.authIdentifier);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _flowState = OtpFlowState.error;
        _errorMessage = error;
      });
      return;
    }

    _clearBoxes();
    setState(() {
      _flowState = OtpFlowState.idle;
    });
    _startResendTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  void _navigateToVerified() {
    if (!mounted) return;
    final verifyResponse = ref.read(otpAuthDelegateProvider).lastVerifyResponse;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (context, animation, secondaryAnimation) => VerifiedScreen(
          phoneNumber: widget.displayPhoneNumber,
          verifyResponse: verifyResponse,
          onStartOver: widget.onStartOver,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _showHelp() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Enter the 6-digit OTP sent to your number. Contact HR support if you need help.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOverlayVisible =
        _flowState == OtpFlowState.sending ||
        _flowState == OtpFlowState.verifying ||
        _flowState == OtpFlowState.success;

    return Theme(
      data: OtpDarkTheme.themeData,
      child: PopScope(
        canPop: !isOverlayVisible,
        child: Scaffold(
          backgroundColor: OtpDarkColors.background,
          body: Stack(
            children: [
              Container(
                decoration: OtpDarkTheme.backgroundGradient,
                child: SafeArea(
                  child: Column(
                    children: [
                      // Top bar: back chevron + Help?
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: isOverlayVisible
                                  ? null
                                  : () => Navigator.of(context).maybePop(),
                              tooltip: 'Back',
                              icon: const Icon(
                                Icons.chevron_left_rounded,
                                size: 30,
                                color: OtpDarkColors.textPrimary,
                              ),
                            ),
                            TextButton(
                              onPressed: isOverlayVisible ? null : _showHelp,
                              child: const Text(
                                'Help?',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: OtpDarkColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: OtpDarkSpacing.horizontalPadding,
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: IntrinsicHeight(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 8),
                                      const Center(
                                        child: OtpIllustration(size: 162),
                                      ),
                                      const SizedBox(height: 28),
                                      const Text(
                                        'Confirmation',
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w700,
                                          color: OtpDarkColors.textPrimary,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      RichText(
                                        text: TextSpan(
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: OtpDarkColors.textSecondary,
                                            height: 1.45,
                                          ),
                                          children: [
                                            const TextSpan(
                                              text:
                                                  'Enter the 6-digit code sent to ',
                                            ),
                                            TextSpan(
                                              text: widget.displayPhoneNumber,
                                              style: const TextStyle(
                                                color:
                                                    OtpDarkColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                      OtpInputRow(
                                        controllers: _controllers,
                                        focusNodes: _focusNodes,
                                        isError: _hasRedBorder,
                                        enabled: !isOverlayVisible,
                                        shakeToken: _shakeToken,
                                        onChanged: _onCodeChanged,
                                        onCompleted: _onCodeCompleted,
                                      ),
                                      const SizedBox(height: 14),
                                      if (_errorMessage != null)
                                        Semantics(
                                          liveRegion: true,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.info_outline_rounded,
                                                size: 16,
                                                color: OtpDarkColors.error,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  _errorMessage!,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: OtpDarkColors.error,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      const Spacer(),
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            top: 24,
                                            bottom: 24,
                                          ),
                                          child: _secondsRemaining > 0
                                              ? Text(
                                                  'Resend code in ${_formatTimer(_secondsRemaining)}',
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: OtpDarkColors
                                                        .textSecondary,
                                                  ),
                                                )
                                              : TextButton(
                                                  onPressed: isOverlayVisible
                                                      ? null
                                                      : _resendCode,
                                                  child: Text(
                                                    AppLocalizations.of(
                                                      context,
                                                    ).resendCode,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: OtpDarkColors
                                                          .accentYellow,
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
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_flowState == OtpFlowState.sending)
                const BouncingDotsOverlay(label: 'Sending code...'),
              if (_flowState == OtpFlowState.verifying)
                const BouncingDotsOverlay(label: 'Verifying...'),
              if (_flowState == OtpFlowState.success)
                VerifiedAnimation(onCompleted: _navigateToVerified),
            ],
          ),
        ),
      ),
    );
  }
}
