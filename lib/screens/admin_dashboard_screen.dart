import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../services/websocket_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/status_badges.dart';

/// Clean KPI-only Admin Home Dashboard.
/// Tapping any KPI or the Queue card opens the shared [GrievancesListScreen]
/// (`/grievances?filter=...`) so Employee and Admin share one list UI.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  AdminDashboardStats? _stats;
  bool _loading = true;
  String? _error;
  StreamSubscription<DashboardRefreshEvent>? _dashboardSub;
  StreamSubscription<void>? _syncSub;

  @override
  void initState() {
    super.initState();
    _loadStats();
    final ws = ref.read(webSocketServiceProvider);
    _dashboardSub = ws.dashboardRefreshStream.listen((_) {
      if (mounted) _loadStats();
    });
    _syncSub = ws.reconnectSyncStream.listen((_) {
      if (mounted) _loadStats();
    });
  }

  @override
  void dispose() {
    _dashboardSub?.cancel();
    _syncSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stats = await ref.read(adminServiceProvider).getDashboardStats();
      if (!mounted) return;
      setState(() => _stats = stats);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openQueue(String filter) async {
    await context.push('/grievances?filter=$filter');
    if (mounted) _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final stats = _stats;

    return AppShell(
      title: 'Admin Dashboard',
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadStats,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Hero Admin Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppGradients.darkHeroCard,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                boxShadow: AppShadows.elevated,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.skyBlue.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: AppColors.skyBlue.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'HR OPERATIONS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AppColors.skyBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.companyName ?? 'Company Portal',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap any stat card to open the filtered grievance queue.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.frostMist.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlue,
                        foregroundColor: AppColors.abyssNavy,
                      ),
                      onPressed: () => context.push('/admin/manage'),
                      icon: const Icon(Icons.tune_rounded, size: 20),
                      label: const Text(
                        'Manage Departments, Categories & Users',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            if (_error != null) ...[
              AlertBanner(message: _error!),
              const SizedBox(height: 14),
            ],

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (stats != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _openQueue('ALL'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    iconAlignment: IconAlignment.end,
                    label: const Text(
                      'View Queue',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.68,
                children: [
                  KpiStatCard(
                    label: 'Total',
                    value: stats.total,
                    accentColor: AppColors.abyssNavy,
                    icon: Icons.inbox_rounded,
                    onTap: () => _openQueue('ALL'),
                  ),
                  KpiStatCard(
                    label: 'Received',
                    value: stats.submitted,
                    accentColor: AppColors.stageReceived,
                    badgeBackground: AppColors.stageReceivedSoft,
                    icon: Icons.mark_email_read_rounded,
                    onTap: () => _openQueue('SUBMITTED'),
                  ),
                  KpiStatCard(
                    label: 'In Review',
                    value: stats.inReview,
                    accentColor: AppColors.stageReview,
                    badgeBackground: AppColors.stageReviewSoft,
                    icon: Icons.visibility_rounded,
                    onTap: () => _openQueue('IN_REVIEW'),
                  ),
                  KpiStatCard(
                    label: 'In Progress',
                    value: stats.inProgress,
                    accentColor: AppColors.stageProgress,
                    badgeBackground: AppColors.stageProgressSoft,
                    icon: Icons.engineering_rounded,
                    onTap: () => _openQueue('IN_PROGRESS'),
                  ),
                  KpiStatCard(
                    label: 'Pending',
                    value: stats.pending,
                    accentColor: AppColors.stageReview,
                    badgeBackground: AppColors.stageReviewSoft,
                    icon: Icons.hourglass_top_rounded,
                    onTap: () => _openQueue('PENDING'),
                  ),
                  KpiStatCard(
                    label: 'Overdue',
                    value: stats.overdue,
                    accentColor: AppColors.stageOverdue,
                    badgeBackground: AppColors.stageOverdueSoft,
                    icon: Icons.warning_amber_rounded,
                    onTap: () => _openQueue('OVERDUE'),
                  ),
                  KpiStatCard(
                    label: 'Resolved',
                    value: stats.resolved,
                    accentColor: AppColors.stageResolved,
                    badgeBackground: AppColors.stageResolvedSoft,
                    icon: Icons.verified_rounded,
                    onTap: () => _openQueue('RESOLVED'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Dedicated redirect card to the shared GrievancesListScreen
              Material(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: InkWell(
                  onTap: () => _openQueue('ALL'),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(color: AppColors.borderColor),
                      boxShadow: AppShadows.card,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.stageProgressSoft,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: const Icon(
                            Icons.list_alt_rounded,
                            color: AppColors.cobaltBlue,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Open Grievance Queue',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Search, filter by status, category, department & priority',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
