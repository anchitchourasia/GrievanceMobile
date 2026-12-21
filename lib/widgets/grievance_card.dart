import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import 'animated_entrance.dart';
import 'status_badges.dart';

String formatDisplayDate(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  try {
    final dt = DateTime.parse(iso).toLocal();
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  } catch (_) {
    return iso;
  }
}

class GrievanceCard extends StatelessWidget {
  const GrievanceCard({
    super.key,
    required this.grievance,
    required this.onTap,
    this.showSubmitter = false,
  });

  final Grievance grievance;
  final VoidCallback onTap;
  final bool showSubmitter;

  Color _accentForGrievance() {
    if (grievance.isOverdue) return AppColors.danger;
    switch (grievance.status.toUpperCase()) {
      case 'RESOLVED':
      case 'CLOSED':
        return AppColors.success;
      case 'IN_PROGRESS':
        return AppColors.primary;
      case 'IN_REVIEW':
        return AppColors.warning;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stripeColor = _accentForGrievance();
    return ScaleTap(
      onTap: onTap,
      child: Material(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: grievance.isOverdue
                    ? AppColors.danger.withValues(alpha: 0.4)
                    : AppColors.borderColor,
              ),
              boxShadow: AppShadows.card,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.md - 1),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 5, color: stripeColor),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.iceMist
                                        .withValues(alpha: 0.75),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.pill),
                                  ),
                                  child: Text(
                                    grievance.displayTicket,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.obsidian,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (grievance.isOverdue) ...[
                                  const StatusPill(
                                    label: 'OVERDUE',
                                    foreground: AppColors.danger,
                                    background: AppColors.dangerSoft,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (grievance.isAnonymous) ...[
                                  const StatusPill(
                                    label: 'Anonymous',
                                    foreground: AppColors.textSecondary,
                                    background: AppColors.bgSubtle,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                buildPriorityBadge(grievance.priority),
                                const SizedBox(width: 6),
                                buildGrievanceStatusBadge(grievance.status),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              grievance.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              grievance.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(
                                  Icons.folder_outlined,
                                  size: 15,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    '${grievance.categoryName ?? 'Category'} · ${grievance.departmentName ?? 'Department'}'
                                    '${showSubmitter ? ' · ${grievance.displaySubmitter}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.schedule,
                                  size: 14,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  formatDisplayDate(grievance.createdAt),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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

class KpiStatCard extends StatelessWidget {
  const KpiStatCard({
    super.key,
    required this.label,
    required this.value,
    this.accentColor = AppColors.glacierCyan,
    this.icon,
    this.onTap,
    this.isSelected = false,
  });

  final String label;
  final int value;
  final Color accentColor;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.iceMist.withValues(alpha: 0.45)
            : AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: isSelected ? AppColors.glacierCyan : AppColors.borderColor,
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedCounter(
                  value: value,
                  style: TextStyle(
                    fontSize: 23,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? AppColors.obsidian : accentColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.15,
                    color: isSelected
                        ? AppColors.obsidian
                        : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (icon != null)
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.glacierCyan
                    : accentColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 18,
                color: isSelected ? AppColors.obsidian : accentColor,
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return card;
    return ScaleTap(
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: card,
      ),
    );
  }
}
