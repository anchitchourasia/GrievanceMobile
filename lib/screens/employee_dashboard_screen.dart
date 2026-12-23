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
import '../widgets/grievance_progress_tracker.dart';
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
    await context.push('/grievances?filter=$filter');
    if (mounted) _loadGrievances();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final l10n = AppLocalizations.of(context);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';

    final totalCount = _grievances.length;
    final activeList = _grievances
        .where((g) => g.status != 'RESOLVED' && g.status != 'CLOSED')
        .toList();
    final activeCount = activeList.length;
    final highUrgentCount = _grievances
        .where((g) => g.priority == 'URGENT' || g.priority == 'HIGH')
        .length;
    final resolvedCount = _grievances
        .where((g) => g.status == 'RESOLVED' || g.status == 'CLOSED')
        .length;
    final spotlight = activeList.isNotEmpty ? activeList.first : null;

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
            // Hero Greeting + Big Friendly Action Button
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
                  Text(
                    isHindi
                        ? 'नमस्ते, ${user?.fullName ?? 'कर्मचारी'}'
                        : 'Hello, ${user?.fullName ?? 'Employee'}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isHindi
                        ? 'कोई समस्या है? आसानी से शिकायत दर्ज करें या स्थिति देखें।'
                        : 'Need help? Raise a complaint or track your updates below.',
                    style: TextStyle(
                      fontSize: 14.5,
                      color: AppColors.frostMist.withValues(alpha: 0.9),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.skyBlue,
                        foregroundColor: AppColors.abyssNavy,
                        textStyle: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () async {
                        await context.push('/employee/new');
                        if (mounted) _loadGrievances();
                      },
                      icon: const Icon(Icons.add_circle_rounded, size: 22),
                      label: Text(l10n.newGrievance),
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
            else ...[
              // Live Order-Style Tracking Spotlight for the latest active complaint
              if (spotlight != null) ...[
                _LiveTrackingSpotlight(
                  grievance: spotlight,
                  isHindi: isHindi,
                  onTap: () async {
                    await context.push('/employee/grievances/${spotlight.id}');
                    if (mounted) _loadGrievances();
                  },
                ),
                const SizedBox(height: 18),
              ],

              // Section header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isHindi ? 'आपकी शिकायतों का सारांश' : 'Your Overview',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _openGrievancesList('ALL'),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    iconAlignment: IconAlignment.end,
                    label: Text(
                      isHindi ? 'सभी देखें' : 'See All',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // 2x2 Catchy Color-Coded KPI Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.65,
                children: [
                  KpiStatCard(
                    label: l10n.totalLabel,
                    value: totalCount,
                    accentColor: AppColors.stageReceived,
                    badgeBackground: AppColors.stageReceivedSoft,
                    icon: Icons.inbox_rounded,
                    onTap: () => _openGrievancesList('ALL'),
                  ),
                  KpiStatCard(
                    label: l10n.openLabel,
                    value: activeCount,
                    accentColor: AppColors.stageReview,
                    badgeBackground: AppColors.stageReviewSoft,
                    icon: Icons.hourglass_top_rounded,
                    onTap: () => _openGrievancesList('ACTIVE'),
                  ),
                  KpiStatCard(
                    label: isHindi ? 'अत्यावश्यक' : 'Urgent',
                    value: highUrgentCount,
                    accentColor: AppColors.stageOverdue,
                    badgeBackground: AppColors.stageOverdueSoft,
                    icon: Icons.priority_high_rounded,
                    onTap: () => _openGrievancesList('URGENT'),
                  ),
                  KpiStatCard(
                    label: l10n.resolvedLabel,
                    value: resolvedCount,
                    accentColor: AppColors.stageResolved,
                    badgeBackground: AppColors.stageResolvedSoft,
                    icon: Icons.verified_rounded,
                    onTap: () => _openGrievancesList('RESOLVED'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveTrackingSpotlight extends StatelessWidget {
  const _LiveTrackingSpotlight({
    required this.grievance,
    required this.isHindi,
    required this.onTap,
  });

  final Grievance grievance;
  final bool isHindi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stage = GrievanceStage.fromStatus(grievance.status);
    final accent = grievance.isOverdue ? AppColors.stageOverdue : stage.color;

    return Material(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: accent.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: AppShadows.card,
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
                      color: grievance.isOverdue
                          ? AppColors.stageOverdueSoft
                          : stage.softColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isHindi ? 'लाइव ट्रैकिंग' : 'LIVE TRACKING',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      grievance.displayTicket,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: accent),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                grievance.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              GrievanceProgressTracker.compact(
                status: grievance.status,
                isOverdue: grievance.isOverdue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
