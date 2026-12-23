import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Glacier Blue Palette (from assets/COLOR/Glacier_blue.jpg):
  // #0A1F44 (abyssNavy), #0D3E7C (oceanBlue), #1579E6 (cobaltBlue),
  // #5BAFF9 (skyBlue), #B9DEFF (softIce), #EAF6FF (frostMist)
  static const Color abyssNavy = Color(0xFF0A1F44);
  static const Color oceanBlue = Color(0xFF0D3E7C);
  static const Color cobaltBlue = Color(0xFF1579E6);
  static const Color skyBlue = Color(0xFF5BAFF9);
  static const Color softIce = Color(0xFFB9DEFF);
  static const Color frostMist = Color(0xFFEAF6FF);

  // Unified system aliases mapped to Glacier Blue for seamless dark & light UI
  static const Color iceMist = frostMist;
  static const Color silverGray = softIce;
  static const Color steelGray = Color(0xFF5E8AB8);
  static const Color slateCharcoal = Color(0xFF1257AD);
  static const Color deepSlate = oceanBlue;
  static const Color obsidian = abyssNavy;
  static const Color glacierCyan = skyBlue;

  static const Color bgPage = frostMist;
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgSubtle = Color(0xFFDCEEFF);

  static const Color textPrimary = abyssNavy;
  static const Color textSecondary = oceanBlue;
  static const Color textMuted = Color(0xFF3E638D);

  static const Color borderColor = softIce;
  static const Color borderFocus = cobaltBlue;

  static const Color primary = cobaltBlue;
  static const Color primaryAccent = oceanBlue;
  static const Color primaryHover = abyssNavy;
  static const Color primarySoft = frostMist;

  static const Color tealAccent = skyBlue;
  static const Color tealSoft = frostMist;

  // Cool emerald-teal semantic success harmonized with Glacier Blue
  static const Color success = Color(0xFF0F766E);
  static const Color successAccent = Color(0xFF14B8A6);
  static const Color successBorder = Color(0xFF99F6E4);
  static const Color successSoft = Color(0xFFF0FDFA);

  // Catchy Order-Tracking Stage Colors (distinct, elderly-friendly contrast)
  static const Color stageReceived = Color(0xFF4F46E5); // Indigo
  static const Color stageReceivedSoft = Color(0xFFEEF2FF);
  static const Color stageReview = Color(
    0xFFD97706,
  ); // Vibrant Amber (readable text)
  static const Color stageReviewDot = Color(0xFFF59E0B);
  static const Color stageReviewSoft = Color(0xFFFFFBEB);
  static const Color stageProgress = Color(0xFF1579E6); // Cobalt Blue
  static const Color stageProgressSoft = Color(0xFFEAF6FF);
  static const Color stageResolved = Color(
    0xFF059669,
  ); // Emerald Green (readable text)
  static const Color stageResolvedDot = Color(0xFF10B981);
  static const Color stageResolvedSoft = Color(0xFFECFDF5);
  static const Color stageOverdue = Color(0xFFDC2626); // Coral Red
  static const Color stageOverdueSoft = Color(0xFFFEF2F2);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
}

class AppGradients {
  AppGradients._();

  static const LinearGradient lightPageBackground = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.45, 1.0],
    colors: [Color(0xFFEAF6FF), Color(0xFFD4E9FF), Color(0xFFF4FAFF)],
  );

  static const LinearGradient darkHeroCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
    colors: [AppColors.abyssNavy, AppColors.oceanBlue, Color(0xFF1257AD)],
  );

  static const LinearGradient darkAuthBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.55, 1.0],
    colors: [AppColors.abyssNavy, Color(0xFF0B2A59), Color(0xFF06132B)],
  );
}

class AppRadii {
  AppRadii._();

  static const double sm = 14.0;
  static const double md = 20.0;
  static const double lg = 26.0;
  static const double pill = 999.0;
}

class AppShadows {
  AppShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: AppColors.obsidian.withValues(alpha: 0.05),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get elevated => [
    BoxShadow(
      color: AppColors.obsidian.withValues(alpha: 0.14),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.glacierCyan,
        primary: AppColors.obsidian,
        onPrimary: Colors.white,
        secondary: AppColors.glacierCyan,
        onSecondary: AppColors.obsidian,
        surface: AppColors.bgSurface,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: AppColors.bgPage,
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineSmall: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        titleMedium: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.35,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.5,
        ),
        bodyMedium: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.45,
        ),
        bodySmall: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
        labelLarge: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgSurface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: const BorderSide(color: AppColors.borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSurface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(
            color: AppColors.glacierCyan,
            width: 1.8,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.glacierCyan,
          foregroundColor: AppColors.obsidian,
          disabledBackgroundColor: AppColors.iceMist,
          disabledForegroundColor: AppColors.slateCharcoal,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.obsidian,
          backgroundColor: AppColors.bgSurface,
          side: const BorderSide(color: AppColors.borderColor, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.obsidian,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderColor,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.obsidian,
        contentTextStyle: const TextStyle(color: AppColors.iceMist),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
