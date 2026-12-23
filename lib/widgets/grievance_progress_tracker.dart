import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import 'grievance_card.dart';

/// 4-stage visual tracking model inspired by online order delivery trackers.
enum GrievanceStage {
  received(
    stepIndex: 0,
    label: 'Received',
    labelHi: 'प्राप्त हुई',
    description: 'Your complaint has been received by HR.',
    descriptionHi: 'आपकी शिकायत HR को प्राप्त हो गई है।',
    color: AppColors.stageReceived,
    dotColor: AppColors.stageReceived,
    softColor: AppColors.stageReceivedSoft,
    icon: Icons.mark_email_read_rounded,
  ),
  review(
    stepIndex: 1,
    label: 'Reviewing',
    labelHi: 'समीक्षा में',
    description: 'An officer is checking your complaint details.',
    descriptionHi: 'अधिकारी आपकी शिकायत की जांच कर रहे हैं।',
    color: AppColors.stageReview,
    dotColor: AppColors.stageReviewDot,
    softColor: AppColors.stageReviewSoft,
    icon: Icons.visibility_rounded,
  ),
  inProgress(
    stepIndex: 2,
    label: 'Working On It',
    labelHi: 'कार्य प्रगति पर',
    description: 'Action is actively being taken to solve this.',
    descriptionHi: 'समस्या सुलझाने पर सक्रिय रूप से काम चल रहा है।',
    color: AppColors.stageProgress,
    dotColor: AppColors.stageProgress,
    softColor: AppColors.stageProgressSoft,
    icon: Icons.engineering_rounded,
  ),
  resolved(
    stepIndex: 3,
    label: 'Resolved',
    labelHi: 'हल हो गई',
    description: 'Your issue has been resolved and closed.',
    descriptionHi: 'आपकी समस्या का समाधान हो गया है।',
    color: AppColors.stageResolved,
    dotColor: AppColors.stageResolvedDot,
    softColor: AppColors.stageResolvedSoft,
    icon: Icons.verified_rounded,
  );

  const GrievanceStage({
    required this.stepIndex,
    required this.label,
    required this.labelHi,
    required this.description,
    required this.descriptionHi,
    required this.color,
    required this.dotColor,
    required this.softColor,
    required this.icon,
  });

  final int stepIndex;
  final String label;
  final String labelHi;
  final String description;
  final String descriptionHi;
  final Color color;
  final Color dotColor;
  final Color softColor;
  final IconData icon;

  String localizedLabel(bool isHindi) => isHindi ? labelHi : label;
  String localizedDescription(bool isHindi) =>
      isHindi ? descriptionHi : description;

  static GrievanceStage fromStatus(String status) {
    switch (status.toUpperCase()) {
      case 'RESOLVED':
      case 'CLOSED':
        return GrievanceStage.resolved;
      case 'IN_PROGRESS':
        return GrievanceStage.inProgress;
      case 'IN_REVIEW':
        return GrievanceStage.review;
      case 'SUBMITTED':
      default:
        return GrievanceStage.received;
    }
  }
}

/// Compact 4-step horizontal order-tracking bar for Home Spotlight & Track cards.
class GrievanceProgressTracker extends StatelessWidget {
  const GrievanceProgressTracker.compact({
    super.key,
    required this.status,
    this.isOverdue = false,
    this.showLabels = true,
  });

  final String status;
  final bool isOverdue;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final stage = GrievanceStage.fromStatus(status);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final stages = GrievanceStage.values;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < stages.length; i++) ...[
              _CompactNode(
                stage: stages[i],
                completed: i < stage.stepIndex,
                active: i == stage.stepIndex,
                isOverdue: isOverdue && i == stage.stepIndex,
                reduceMotion: reduceMotion,
              ),
              if (i < stages.length - 1)
                Expanded(
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: i < stage.stepIndex
                          ? stages[i].dotColor
                          : AppColors.borderColor.withValues(alpha: 0.7),
                    ),
                  ),
                ),
            ],
          ],
        ),
        if (showLabels) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              for (final s in stages)
                Expanded(
                  child: Text(
                    s.localizedLabel(isHindi),
                    textAlign: s.stepIndex == 0
                        ? TextAlign.start
                        : (s.stepIndex == stages.length - 1
                              ? TextAlign.end
                              : TextAlign.center),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: s.stepIndex == stage.stepIndex
                          ? FontWeight.w800
                          : FontWeight.w500,
                      color: s.stepIndex == stage.stepIndex
                          ? (isOverdue ? AppColors.stageOverdue : s.color)
                          : (s.stepIndex < stage.stepIndex
                                ? AppColors.textPrimary
                                : AppColors.textMuted),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CompactNode extends StatefulWidget {
  const _CompactNode({
    required this.stage,
    required this.completed,
    required this.active,
    required this.isOverdue,
    required this.reduceMotion,
  });

  final GrievanceStage stage;
  final bool completed;
  final bool active;
  final bool isOverdue;
  final bool reduceMotion;

  @override
  State<_CompactNode> createState() => _CompactNodeState();
}

class _CompactNodeState extends State<_CompactNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _CompactNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final shouldPulse =
        widget.active &&
        widget.stage != GrievanceStage.resolved &&
        !widget.reduceMotion;
    if (shouldPulse) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
    } else if (_pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isOverdue
        ? AppColors.stageOverdue
        : widget.stage.dotColor;

    if (widget.completed) {
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
      );
    }

    if (widget.active) {
      final dot = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.38),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(widget.stage.icon, size: 13, color: Colors.white),
      );

      if (widget.stage == GrievanceStage.resolved || widget.reduceMotion) {
        return dot;
      }
      return AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          final scale = 1.0 + (_pulse.value * 0.1);
          return Transform.scale(scale: scale, child: child);
        },
        child: dot,
      );
    }

    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderColor, width: 2),
      ),
    );
  }
}

/// Full vertical Amazon/Swiggy-style tracking timeline for Grievance Detail.
class GrievanceVerticalTimeline extends StatelessWidget {
  const GrievanceVerticalTimeline({super.key, required this.grievance});

  final Grievance grievance;

  @override
  Widget build(BuildContext context) {
    final current = GrievanceStage.fromStatus(grievance.status);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';
    final stages = GrievanceStage.values;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_shipping_outlined,
                color: current.color,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                isHindi ? 'शिकायत ट्रैकिंग' : 'Complaint Tracking',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: grievance.isOverdue
                      ? AppColors.stageOverdueSoft
                      : current.softColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  grievance.isOverdue
                      ? (isHindi ? 'विलंबित' : 'DELAYED')
                      : current.localizedLabel(isHindi).toUpperCase(),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: grievance.isOverdue
                        ? AppColors.stageOverdue
                        : current.color,
                  ),
                ),
              ),
            ],
          ),
          if (grievance.isOverdue) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.stageOverdueSoft,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: AppColors.stageOverdue.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.priority_high_rounded,
                    color: AppColors.stageOverdue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isHindi
                          ? 'अपेक्षित समय से अधिक लग रहा है — HR को सूचित किया गया है।'
                          : 'Taking longer than expected — HR is notified.',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.stageOverdue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          for (var i = 0; i < stages.length; i++) ...[
            _TimelineStepRow(
              stage: stages[i],
              isCompleted: i < current.stepIndex,
              isActive: i == current.stepIndex,
              isLast: i == stages.length - 1,
              isHindi: isHindi,
              detail: _detailForStage(stages[i], current, isHindi),
            ),
          ],
        ],
      ),
    );
  }

  _StageDetail _detailForStage(
    GrievanceStage stage,
    GrievanceStage current,
    bool isHindi,
  ) {
    final publicReplies = grievance.replies
        .where((r) => !r.isInternalNote && r.message.trim().isNotEmpty)
        .toList();

    GrievanceReply? resolutionReply;
    for (final r in publicReplies.reversed) {
      if (r.message.trim().toLowerCase().startsWith('resolution remark:')) {
        resolutionReply = r;
        break;
      }
    }
    // When resolved via `resolutionNote`, the backend stores the remark
    // without the legacy "Resolution Remark:" prefix — show the latest public
    // reply under the Resolved stage rather than Working On It.
    if (resolutionReply == null &&
        current == GrievanceStage.resolved &&
        publicReplies.isNotEmpty) {
      resolutionReply = publicReplies.last;
    }

    final nonResolutionReplies = publicReplies
        .where((r) => r != resolutionReply)
        .toList();

    switch (stage) {
      case GrievanceStage.received:
        return _StageDetail(
          dateText: grievance.createdAt != null
              ? formatDisplayDate(grievance.createdAt)
              : null,
          actorText: grievance.departmentName,
        );
      case GrievanceStage.review:
        final reached = current.stepIndex >= stage.stepIndex;
        final firstUpdate = nonResolutionReplies.isNotEmpty
            ? nonResolutionReplies.first
            : null;
        return _StageDetail(
          dateText: reached
              ? formatDisplayDate(firstUpdate?.createdAt ?? grievance.createdAt)
              : null,
          actorText:
              (grievance.departmentName != null &&
                  grievance.departmentName!.isNotEmpty)
              ? (isHindi
                    ? 'विभाग: ${grievance.departmentName}'
                    : 'Dept: ${grievance.departmentName}')
              : null,
        );
      case GrievanceStage.inProgress:
        final reached = current.stepIndex >= stage.stepIndex;
        final latestUpdate = nonResolutionReplies.isNotEmpty
            ? nonResolutionReplies.last
            : null;
        return _StageDetail(
          dateText: reached && latestUpdate?.createdAt != null
              ? formatDisplayDate(latestUpdate!.createdAt)
              : null,
          actorText:
              (grievance.assignedToName != null &&
                  grievance.assignedToName!.isNotEmpty)
              ? (isHindi
                    ? 'अधिकारी: ${grievance.assignedToName}'
                    : 'Officer: ${grievance.assignedToName}')
              : null,
          remarkText: reached ? latestUpdate?.message.trim() : null,
        );
      case GrievanceStage.resolved:
        final isResolved = current == GrievanceStage.resolved;
        if (!isResolved) {
          return _StageDetail(
            dateText: grievance.slaDueAt != null
                ? (isHindi
                      ? 'अपेक्षित: ${formatDisplayDate(grievance.slaDueAt)}'
                      : 'Expected: ${formatDisplayDate(grievance.slaDueAt)}')
                : null,
          );
        }
        final rawRemark = resolutionReply?.message.trim();
        final cleanRemark = rawRemark?.replaceFirst(
          RegExp(r'^Resolution Remark:\s*', caseSensitive: false),
          '',
        );
        final resolvedDate =
            resolutionReply?.createdAt ??
            (publicReplies.isNotEmpty ? publicReplies.last.createdAt : null) ??
            grievance.createdAt;
        return _StageDetail(
          dateText: resolvedDate != null
              ? formatDisplayDate(resolvedDate)
              : null,
          actorText: resolutionReply?.createdByName ?? grievance.assignedToName,
          remarkText: (cleanRemark != null && cleanRemark.isNotEmpty)
              ? cleanRemark
              : null,
        );
    }
  }
}

class _StageDetail {
  const _StageDetail({this.dateText, this.actorText, this.remarkText});

  final String? dateText;
  final String? actorText;
  final String? remarkText;
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.stage,
    required this.isCompleted,
    required this.isActive,
    required this.isLast,
    required this.isHindi,
    required this.detail,
  });

  final GrievanceStage stage;
  final bool isCompleted;
  final bool isActive;
  final bool isLast;
  final bool isHindi;
  final _StageDetail detail;

  @override
  Widget build(BuildContext context) {
    final highlighted = isCompleted || isActive;
    final circleColor = highlighted ? stage.dotColor : AppColors.bgSubtle;
    final iconColor = highlighted ? Colors.white : AppColors.textMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: isActive ? 34 : 28,
                  height: isActive ? 34 : 28,
                  decoration: BoxDecoration(
                    color: circleColor,
                    shape: BoxShape.circle,
                    border: isActive
                        ? Border.all(
                            color: stage.dotColor.withValues(alpha: 0.35),
                            width: 4,
                          )
                        : null,
                  ),
                  child: Icon(
                    isCompleted ? Icons.check_rounded : stage.icon,
                    size: isActive ? 17 : 15,
                    color: iconColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: isCompleted
                            ? stage.dotColor
                            : AppColors.borderColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.localizedLabel(isHindi),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w700,
                      color: highlighted
                          ? (isActive ? stage.color : AppColors.textPrimary)
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stage.localizedDescription(isHindi),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      color: highlighted
                          ? AppColors.textSecondary
                          : AppColors.textMuted,
                    ),
                  ),
                  if (detail.dateText != null || detail.actorText != null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (detail.dateText != null)
                          _MetaChip(
                            icon: Icons.schedule_rounded,
                            label: detail.dateText!,
                            color: isActive ? stage.color : AppColors.textMuted,
                            bg: isActive ? stage.softColor : AppColors.bgSubtle,
                          ),
                        if (detail.actorText != null)
                          _MetaChip(
                            icon:
                                stage == GrievanceStage.inProgress ||
                                    stage == GrievanceStage.resolved
                                ? Icons.person_outline_rounded
                                : Icons.business_rounded,
                            label: detail.actorText!,
                            color: AppColors.textSecondary,
                            bg: AppColors.bgSubtle,
                          ),
                      ],
                    ),
                  ],
                  if (detail.remarkText != null &&
                      detail.remarkText!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: stage.softColor,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                          color: stage.dotColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.comment_rounded,
                            size: 15,
                            color: stage.color,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              detail.remarkText!,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
