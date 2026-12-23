import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/otp_dark_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/auth_models.dart';
import '../providers/app_providers.dart';

/// Final "You're verified" screen after the padlock/check success animation.
/// Automatically navigates into the portal shortly after displaying confirmation.
class VerifiedScreen extends ConsumerStatefulWidget {
  const VerifiedScreen({
    super.key,
    required this.phoneNumber,
    required this.onStartOver,
    this.verifyResponse,
  });

  final String phoneNumber;
  final VoidCallback onStartOver;
  final OtpVerifyResponse? verifyResponse;

  @override
  ConsumerState<VerifiedScreen> createState() => _VerifiedScreenState();
}

class _VerifiedScreenState extends ConsumerState<VerifiedScreen> {
  static const Duration _autoRedirectDelay = Duration(milliseconds: 650);
  Timer? _redirectTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _redirectTimer = Timer(_autoRedirectDelay, _proceedToPortal);
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    super.dispose();
  }

  Future<void> _proceedToPortal() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    final res = widget.verifyResponse;
    if (res != null) {
      final router = GoRouter.of(context);
      await ref.read(authStateProvider.notifier).setAuthenticatedSession(res);
      router.go(res.user.role.homeRoute);
      return;
    }
    widget.onStartOver();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: OtpDarkTheme.themeData,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: OtpDarkColors.background,
          body: SizedBox.expand(
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: OtpDarkTheme.backgroundGradient,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OtpDarkSpacing.horizontalPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                    const Spacer(flex: 3),
                    // Layered check circles: translucent outer + bright inner
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              color: OtpDarkColors.buttonGold.withValues(
                                alpha: 0.22,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.check_rounded,
                                size: 58,
                                color: OtpDarkColors.buttonGold.withValues(
                                  alpha: 0.22,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              color: OtpDarkColors.accentYellow,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 38,
                              color: OtpDarkColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      AppLocalizations.of(context).verifiedTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: OtpDarkColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(
                        context,
                      ).verifiedSubtitle(widget.phoneNumber),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: OtpDarkColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                      const Spacer(flex: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
