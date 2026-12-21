import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/status_badges.dart';

class EmployeeDashboardScreen extends ConsumerStatefulWidget {
  const EmployeeDashboardScreen({super.key});

  @override
  ConsumerState<EmployeeDashboardScreen> createState() =>
      _EmployeeDashboardScreenState();
}

class _EmployeeDashboardScreenState
    extends ConsumerState<EmployeeDashboardScreen> {
  List<Grievance> _grievances = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadGrievances();
  }

  Future<void> _loadGrievances() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(grievanceServiceProvider).getMyGrievances();
      if (!mounted) return;
      setState(() => _grievances = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openGrievancesList(String filter) async {
    await context.push('/employee/grievances?filter=$filter');
    if (mounted) _loadGrievances();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final l10n = AppLocalizations.of(context);

    final totalCount = _grievances.length;
    final activeCount = _grievances
        .where((g) => g.status != 'RESOLVED' && g.status != 'CLOSED')
        .length;
    final highUrgentCount = _grievances
        .where((g) => g.priority == 'URGENT' || g.priority == 'HIGH')
        .length;
    final resolvedCount = _grievances
        .where((g) => g.status == 'RESOLVED' || g.status == 'CLOSED')
        .length;

    return AppShell(
      title: l10n.appName,
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l10n.refresh,
          onPressed: _loading ? null : _loadGrievances,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _loadGrievances,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            // Hero Greeting Card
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.glacierCyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: AppColors.glacierCyan.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          user?.companyName ?? 'Workplace Portal',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.glacierCyan,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (activeCount > 0)
                        Text(
                          '$activeCount ${l10n.openLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.iceMist,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Hello, ${user?.fullName ?? 'Employee'}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${user?.department ?? 'General'} · Track or raise confidential workplace concerns',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.iceMist.withValues(alpha: 0.85),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await context.push('/employee/new');
                      if (mounted) _loadGrievances();
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: Text(l10n.newGrievance),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (_error != null) ...[
              AlertBanner(message: _error!),
              const SizedBox(height: 14),
            ],

            // Section header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Overview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () => _openGrievancesList('ALL'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.myGrievances,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // 2x2 KPI Grid — each card redirects to /employee/grievances with filter
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.75,
                children: [
                  KpiStatCard(
                    label: l10n.totalLabel,
                    value: totalCount,
                    accentColor: AppColors.obsidian,
                    icon: Icons.assignment_outlined,
                    onTap: () => _openGrievancesList('ALL'),
                  ),
                  KpiStatCard(
                    label: l10n.openLabel,
                    value: activeCount,
                    accentColor: AppColors.warning,
                    icon: Icons.pending_actions_outlined,
                    onTap: () => _openGrievancesList('ACTIVE'),
                  ),
                  KpiStatCard(
                    label: 'High / Urgent',
                    value: highUrgentCount,
                    accentColor: AppColors.danger,
                    icon: Icons.priority_high,
                    onTap: () => _openGrievancesList('URGENT'),
                  ),
                  KpiStatCard(
                    label: l10n.resolvedLabel,
                    value: resolvedCount,
                    accentColor: AppColors.successAccent,
                    badgeBackground: AppColors.successSoft,
                    icon: Icons.check_circle_outline,
                    onTap: () => _openGrievancesList('RESOLVED'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Dedicated redirect card to the filtered grievances list page
              Material(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: InkWell(
                  onTap: () => _openGrievancesList('ALL'),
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
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: const Icon(
                            Icons.list_alt_rounded,
                            color: AppColors.obsidian,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.myGrievances,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Search, filter by priority or status, and view updates',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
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
