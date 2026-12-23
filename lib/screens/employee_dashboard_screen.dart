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
        .toList()
      ..sort((a, b) {
        if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
        final pa = _priorityRank(a.priority);
        final pb = _priorityRank(b.priority);
        if (pa != pb) return pb.compareTo(pa);
        final da = a.createdAt ?? '';
        final db = b.createdAt ?? '';
        final cmp = db.compareTo(da);
        if (cmp != 0) return cmp;
        return b.id.compareTo(a.id);
      });
    final activeCount = activeList.length;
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
              // Smart Multi-Ticket Live Order-Style Tracking Carousel
              if (activeList.isNotEmpty) ...[
                _LiveTrackingCarousel(
                  grievances: activeList,
                  isHindi: isHindi,
                  onTapGrievance: (g) async {
                    await context.push('/employee/grievances/${g.id}');
                    if (mounted) _loadGrievances();
                  },
                  onSeeAllActive: () => _openGrievancesList('ACTIVE'),
                ),
                const SizedBox(height: 12),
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

int _priorityRank(String priority) {
  switch (priority.toUpperCase()) {
    case 'URGENT':
      return 4;
    case 'HIGH':
      return 3;
    case 'MEDIUM':
      return 2;
    case 'LOW':
    default:
      return 1;
  }
}

class _LiveTrackingCarousel extends StatefulWidget {
  const _LiveTrackingCarousel({
    required this.grievances,
    required this.isHindi,
    required this.onTapGrievance,
    required this.onSeeAllActive,
  });

  final List<Grievance> grievances;
  final bool isHindi;
  final ValueChanged<Grievance> onTapGrievance;
  final VoidCallback onSeeAllActive;

  @override
  State<_LiveTrackingCarousel> createState() => _LiveTrackingCarouselState();
}

class _LiveTrackingCarouselState extends State<_LiveTrackingCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 1.0);
  }

  @override
  void didUpdateWidget(covariant _LiveTrackingCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentIndex >= widget.grievances.length) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= widget.grievances.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.grievances;
    final hasMultiple = items.length > 1;
    final isHindi = widget.isHindi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          children: [
            const Icon(
              Icons.track_changes_rounded,
              size: 20,
              color: AppColors.cobaltBlue,
            ),
            const SizedBox(width: 6),
            Text(
              isHindi ? 'लाइव ट्रैकिंग' : 'Live Tracking',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.cobaltBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${items.length}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cobaltBlue,
                ),
              ),
            ),
            const Spacer(),
            if (hasMultiple)
              TextButton(
                onPressed: widget.onSeeAllActive,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  isHindi ? 'सभी (${items.length})' : 'View All',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Single card or swipeable multi-card carousel
        if (!hasMultiple)
          _TrackingCard(
            grievance: items.first,
            isHindi: isHindi,
            onTap: () => widget.onTapGrievance(items.first),
          )
        else ...[
          SizedBox(
            height: 146,
            child: PageView.builder(
              controller: _pageController,
              itemCount: items.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (context, idx) {
                final g = items[idx];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: _TrackingCard(
                    grievance: g,
                    isHindi: isHindi,
                    indexLabel: '${idx + 1}/${items.length}',
                    onTap: () => widget.onTapGrievance(g),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // Compact Prev / Color-Coded Dots / Next bar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _NavArrowButton(
                icon: Icons.chevron_left_rounded,
                enabled: _currentIndex > 0,
                onTap: () => _goToPage(_currentIndex - 1),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        GestureDetector(
                          onTap: () => _goToPage(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _currentIndex ? 20 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: i == _currentIndex
                                  ? (items[i].isOverdue
                                        ? AppColors.stageOverdue
                                        : GrievanceStage.fromStatus(
                                            items[i].status,
                                          ).dotColor)
                                  : (items[i].isOverdue
                                        ? AppColors.stageOverdue.withValues(
                                            alpha: 0.35,
                                          )
                                        : AppColors.borderColor),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NavArrowButton(
                icon: Icons.chevron_right_rounded,
                enabled: _currentIndex < items.length - 1,
                onTap: () => _goToPage(_currentIndex + 1),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _NavArrowButton extends StatelessWidget {
  const _NavArrowButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled ? AppColors.bgSurface : AppColors.bgSubtle,
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled
                ? AppColors.cobaltBlue.withValues(alpha: 0.4)
                : AppColors.borderColor,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? AppColors.cobaltBlue : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({
    required this.grievance,
    required this.isHindi,
    required this.onTap,
    this.indexLabel,
  });

  final Grievance grievance;
  final bool isHindi;
  final VoidCallback onTap;
  final String? indexLabel;

  @override
  Widget build(BuildContext context) {
    final stage = GrievanceStage.fromStatus(grievance.status);
    final accent = grievance.isOverdue ? AppColors.stageOverdue : stage.color;
    final softBg = grievance.isOverdue
        ? AppColors.stageOverdueSoft
        : stage.softColor;

    return Material(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(
              color: accent.withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          grievance.isOverdue
                              ? Icons.priority_high_rounded
                              : stage.icon,
                          size: 12.5,
                          color: accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          grievance.isOverdue
                              ? (isHindi ? 'विलंबित' : 'DELAYED')
                              : stage.localizedLabel(isHindi).toUpperCase(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      grievance.displayTicket,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (indexLabel != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        indexLabel!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Icon(Icons.chevron_right_rounded, color: accent, size: 20),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                grievance.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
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
