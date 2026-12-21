import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Dark-surface palette for the Intro → Login → OTP verification flow,
/// strictly derived from the system [AppColors] tokens (`obsidian`,
/// `deepSlate`, `slateCharcoal`, `steelGray`, `silverGray`, `iceMist`,
/// `glacierCyan`, plus semantic `danger`).
class OtpDarkColors {
  OtpDarkColors._();

  // Base canvas & elevated surfaces (from AppColors)
  static const Color background = AppColors.obsidian; // #1C1F23
  static const Color backgroundEnd = Color(0xFF15181C); // deep obsidian shade
  static const Color surface = AppColors.deepSlate; // #343A44
  static const Color surfaceElevated = AppColors.slateCharcoal; // #4A5464
  static const Color borderSubtle = AppColors.slateCharcoal; // #4A5464

  // Signature brand accent (from AppColors)
  static const Color accentYellow = AppColors.glacierCyan; // #75C2DB
  static const Color buttonGold = AppColors.glacierCyan; // #75C2DB
  static const Color buttonGoldPressed = AppColors.iceMist; // #CBDCE8
  static const Color buttonDisabledBg = AppColors.deepSlate; // #343A44
  static const Color buttonDisabledText = AppColors.steelGray; // #6D727F

  // Typography colors (from AppColors)
  static const Color textPrimary = AppColors.iceMist; // #CBDCE8
  static const Color textSecondary = AppColors.silverGray; // #9D9DA1
  static const Color textMuted = AppColors.steelGray; // #6D727F
  static const Color textDark = AppColors.obsidian; // #1C1F23

  // Semantic error & overlays
  static const Color error = AppColors.danger; // #B91C1C
  static const Color speechMaroon = AppColors.deepSlate; // #343A44
  static const Color backdropScrim = Color(0xC21C1F23);
}

class OtpDarkSpacing {
  OtpDarkSpacing._();

  static const double horizontalPadding = 24.0;
  static const double buttonHeight = 52.0;
  static const double buttonRadius = AppRadii.pill;
  static const double fieldRadius = AppRadii.sm; // 14.0
  static const double otpBoxRadius = AppRadii.sm; // 14.0
  static const double otpBoxWidth = 48.0;
  static const double otpBoxHeight = 56.0;
}

class OtpDarkDurations {
  OtpDarkDurations._();

  static const Duration demoDelay = Duration(milliseconds: 800);
  static const Duration dotBounceLoop = Duration(milliseconds: 900);
  static const Duration autoSubmitDelay = Duration(milliseconds: 200);
  static const Duration digitPopIn = Duration(milliseconds: 180);
  static const Duration errorAutoClear = Duration(milliseconds: 900);
  static const Duration errorShake = Duration(milliseconds: 360);
  static const Duration successAnimation = Duration(milliseconds: 1500);
  static const Duration resendSeconds = Duration(seconds: 60);
  static const Duration keyboardSlide = Duration(milliseconds: 280);
  static const Duration pageTransition = Duration(milliseconds: 440);
}

enum OtpFlowState { idle, sending, verifying, error, success }

class OtpDarkTheme {
  OtpDarkTheme._();

  static ThemeData get themeData {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: OtpDarkColors.background,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.dark,
        primary: AppColors.glacierCyan,
        onPrimary: AppColors.obsidian,
        secondary: AppColors.iceMist,
        onSecondary: AppColors.obsidian,
        surface: AppColors.deepSlate,
        onSurface: AppColors.iceMist,
        error: AppColors.danger,
        onError: Colors.white,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.glacierCyan,
        selectionColor: Color(0x5575C2DB),
        selectionHandleColor: AppColors.glacierCyan,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.glacierCyan,
          foregroundColor: AppColors.obsidian,
          disabledBackgroundColor: AppColors.deepSlate,
          disabledForegroundColor: AppColors.steelGray,
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.deepSlate,
        contentTextStyle: const TextStyle(color: AppColors.iceMist),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          side: const BorderSide(color: AppColors.slateCharcoal),
        ),
      ),
    );
  }

  static const BoxDecoration backgroundGradient = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [AppColors.obsidian, Color(0xFF15181C)],
    ),
  );
}
