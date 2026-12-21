import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.borderColor,
    this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color? borderColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: borderColor ?? foreground.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget buildPriorityBadge(String priority) {
  switch (priority.toUpperCase()) {
    case 'URGENT':
      return const StatusPill(
        label: 'URGENT',
        foreground: AppColors.danger,
        background: AppColors.dangerSoft,
        icon: Icons.priority_high,
      );
    case 'HIGH':
      return const StatusPill(
        label: 'HIGH',
        foreground: AppColors.warning,
        background: AppColors.warningSoft,
      );
    case 'MEDIUM':
      return const StatusPill(
        label: 'MEDIUM',
        foreground: AppColors.primary,
        background: AppColors.primarySoft,
      );
    case 'LOW':
    default:
      return const StatusPill(
        label: 'LOW',
        foreground: AppColors.textSecondary,
        background: AppColors.bgSubtle,
      );
  }
}

Widget buildGrievanceStatusBadge(String status) {
  switch (status.toUpperCase()) {
    case 'RESOLVED':
    case 'CLOSED':
      return StatusPill(
        label: status.toUpperCase(),
        foreground: AppColors.success,
        background: AppColors.successSoft,
        borderColor: AppColors.successBorder,
        icon: Icons.check_circle_outline,
      );
    case 'IN_PROGRESS':
      return const StatusPill(
        label: 'IN PROGRESS',
        foreground: AppColors.primary,
        background: AppColors.primarySoft,
        icon: Icons.autorenew,
      );
    case 'IN_REVIEW':
      return const StatusPill(
        label: 'IN REVIEW',
        foreground: AppColors.warning,
        background: AppColors.warningSoft,
        icon: Icons.visibility_outlined,
      );
    case 'SUBMITTED':
    default:
      return const StatusPill(
        label: 'SUBMITTED',
        foreground: AppColors.textSecondary,
        background: AppColors.bgSubtle,
        icon: Icons.inbox_outlined,
      );
  }
}

Widget buildActiveBadge(bool isActive) {
  return isActive
      ? const StatusPill(
          label: 'Active',
          foreground: AppColors.success,
          background: AppColors.successSoft,
          borderColor: AppColors.successBorder,
        )
      : const StatusPill(
          label: 'Inactive',
          foreground: AppColors.danger,
          background: AppColors.dangerSoft,
        );
}

class AlertBanner extends StatelessWidget {
  const AlertBanner({
    super.key,
    required this.message,
    this.isWarning = false,
    this.isSuccess = false,
    this.isInfo = false,
    this.trailing,
  });

  final String message;
  final bool isWarning;
  final bool isSuccess;
  final bool isInfo;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    final IconData icon;

    if (isSuccess) {
      fg = AppColors.success;
      bg = AppColors.successSoft;
      icon = Icons.check_circle_outline;
    } else if (isWarning) {
      fg = AppColors.warning;
      bg = AppColors.warningSoft;
      icon = Icons.warning_amber_rounded;
    } else if (isInfo) {
      fg = AppColors.primary;
      bg = AppColors.primarySoft;
      icon = Icons.info_outline;
    } else {
      fg = AppColors.danger;
      bg = AppColors.dangerSoft;
      icon = Icons.error_outline;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: isSuccess
              ? AppColors.successAccent
              : fg.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: fg,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
