import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/otp_dark_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/auth_models.dart';
import '../providers/app_providers.dart';

/// Final "You're verified" screen after the padlock/check success animation.
class VerifiedScreen extends ConsumerWidget {
  const VerifiedScreen({
    super.key,
    required this.phoneNumber,
    required this.onStartOver,
    this.verifyResponse,
  });

  final String phoneNumber;
  final VoidCallback onStartOver;
  final OtpVerifyResponse? verifyResponse;

  Future<void> _handlePrimaryAction(BuildContext context, WidgetRef ref) async {
    final res = verifyResponse;
    if (res != null) {
      await ref.read(authStateProvider.notifier).setAuthenticatedSession(res);
      if (!context.mounted) return;
      context.go(res.user.role.homeRoute);
      return;
    }
    onStartOver();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRealSession = verifyResponse != null;

    return Theme(
      data: OtpDarkTheme.themeData,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: OtpDarkColors.background,
          body: Container(
            decoration: OtpDarkTheme.backgroundGradient,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OtpDarkSpacing.horizontalPadding,
                ),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    // Layered check circles: translucent mustard outer + bright yellow inner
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
                      ).verifiedSubtitle(phoneNumber),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: OtpDarkColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const Spacer(flex: 5),
                    SizedBox(
                      width: double.infinity,
                      height: OtpDarkSpacing.buttonHeight,
                      child: ElevatedButton(
                        onPressed: () => _handlePrimaryAction(context, ref),
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.pressed)) {
                              return OtpDarkColors.buttonGoldPressed;
                            }
                            return OtpDarkColors.buttonGold;
                          }),
                          foregroundColor: WidgetStateProperty.all(
                            OtpDarkColors.textDark,
                          ),
                          elevation: WidgetStateProperty.all(0),
                          shape: WidgetStateProperty.all(const StadiumBorder()),
                        ),
                        child: Text(
                          isRealSession
                              ? 'Continue to Portal'
                              : AppLocalizations.of(context).startOver,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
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
