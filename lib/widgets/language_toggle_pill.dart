import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/otp_dark_theme.dart';
import '../providers/app_providers.dart';

/// Compact EN / हिं language switcher pill that works on both dark onboarding
/// surfaces and light portal surfaces.
class LanguageTogglePill extends ConsumerWidget {
  const LanguageTogglePill({super.key, this.darkSurface = false});

  final bool darkSurface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHindi = ref.watch(localeProvider).languageCode == 'hi';
    final bgColor = darkSurface
        ? OtpDarkColors.surface.withValues(alpha: 0.85)
        : AppColors.bgSubtle;
    final borderColor = darkSurface
        ? OtpDarkColors.borderSubtle
        : AppColors.borderColor;
    final activeBg = darkSurface
        ? OtpDarkColors.accentYellow
        : AppColors.glacierCyan;
    final activeFg = AppColors.obsidian;
    final inactiveFg = darkSurface
        ? OtpDarkColors.textSecondary
        : AppColors.textMuted;

    return Semantics(
      button: true,
      label: 'Switch language',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Segment(
              label: 'EN',
              selected: !isHindi,
              activeBg: activeBg,
              activeFg: activeFg,
              inactiveFg: inactiveFg,
              onTap: () => ref
                  .read(localeProvider.notifier)
                  .setLocale(const Locale('en')),
            ),
            _Segment(
              label: 'हिं',
              selected: isHindi,
              activeBg: activeBg,
              activeFg: activeFg,
              inactiveFg: inactiveFg,
              onTap: () => ref
                  .read(localeProvider.notifier)
                  .setLocale(const Locale('hi')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? activeFg : inactiveFg,
          ),
        ),
      ),
    );
  }
}
