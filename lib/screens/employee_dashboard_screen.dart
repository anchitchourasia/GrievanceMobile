import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/animated_entrance.dart';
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
  final _searchController = TextEditingController();
  String _selectedPriority = '';
  String _kpiFilter = 'ALL'; // ALL, ACTIVE, URGENT, RESOLVED
  bool _loading = true;
  String? _error;
  List<Grievance> _grievances = const [];

  @override
  void initState() {
    super.initState();
    _loadGrievances();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGrievances() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref.read(grievanceServiceProvider).getMyGrievances();
      if (!mounted) return;
      setState(() => _grievances = items);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Grievance> get _filteredGrievances {
    final query = _searchController.text.trim().toLowerCase();
    return _grievances.where((g) {
      if (_kpiFilter == 'ACTIVE' &&
          (g.status == 'RESOLVED' || g.status == 'CLOSED')) {
        return false;
      }
      if (_kpiFilter == 'URGENT' &&
          g.priority != 'URGENT' &&
          g.priority != 'HIGH') {
        return false;
      }
      if (_kpiFilter == 'RESOLVED' &&
          g.status != 'RESOLVED' &&
          g.status != 'CLOSED') {
        return false;
      }
      if (_selectedPriority.isNotEmpty &&
          g.priority.toUpperCase() != _selectedPriority) {
        return false;
      }
      if (query.isEmpty) return true;
      return g.title.toLowerCase().contains(query) ||
          g.description.toLowerCase().contains(query) ||
          (g.ticketNumber ?? '').toLowerCase().contains(query) ||
          (g.categoryName ?? '').toLowerCase().contains(query) ||
          (g.departmentName ?? '').toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;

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

    final filtered = _filteredGrievances;

    return AppShell(
      title: 'Employee Portal',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadGrievances,
          icon: const Icon(Icons.refresh),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.obsidian,
        foregroundColor: AppColors.glacierCyan,
        shape: const StadiumBorder(),
        onPressed: () async {
          await context.push('/employee/new');
          if (mounted) _loadGrievances();
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'New Grievance',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadGrievances,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.obsidian, AppColors.deepSlate],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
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
                            horizontal: 10, vertical: 4),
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
                          '$activeCount Open',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.iceMist,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hello, ${user?.fullName ?? 'Employee'}',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${user?.department ?? 'General'} · Track or raise confidential workplace concerns',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.iceMist.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await context.push('/employee/new');
                      if (mounted) _loadGrievances();
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Raise a Grievance'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.85,
              children: [
                KpiStatCard(
                  label: 'Total',
                  value: totalCount,
                  accentColor: AppColors.obsidian,
                  icon: Icons.assignment_outlined,
                  isSelected: _kpiFilter == 'ALL',
                  onTap: () => setState(() => _kpiFilter = 'ALL'),
                ),
                KpiStatCard(
                  label: 'Active / Open',
                  value: activeCount,
                  accentColor: AppColors.warning,
                  icon: Icons.pending_actions_outlined,
                  isSelected: _kpiFilter == 'ACTIVE',
                  onTap: () => setState(() => _kpiFilter =
                      _kpiFilter == 'ACTIVE' ? 'ALL' : 'ACTIVE'),
                ),
                KpiStatCard(
                  label: 'High / Urgent',
                  value: highUrgentCount,
                  accentColor: AppColors.danger,
                  icon: Icons.priority_high,
                  isSelected: _kpiFilter == 'URGENT',
                  onTap: () => setState(() => _kpiFilter =
                      _kpiFilter == 'URGENT' ? 'ALL' : 'URGENT'),
                ),
                KpiStatCard(
                  label: 'Resolved',
                  value: resolvedCount,
                  accentColor: AppColors.success,
                  icon: Icons.check_circle_outline,
                  isSelected: _kpiFilter == 'RESOLVED',
                  onTap: () => setState(() => _kpiFilter =
                      _kpiFilter == 'RESOLVED' ? 'ALL' : 'RESOLVED'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search ticket, title, category...',
                prefixIcon: const Icon(Icons.search, size: 19),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  borderSide: const BorderSide(color: AppColors.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  borderSide: const BorderSide(color: AppColors.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  borderSide: const BorderSide(
                      color: AppColors.glacierCyan, width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in const [
                    ('', 'All Priorities'),
                    ('LOW', 'Low'),
                    ('MEDIUM', 'Medium'),
                    ('HIGH', 'High'),
                    ('URGENT', 'Urgent'),
                  ]) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _selectedPriority == entry.$1,
                        selectedColor: AppColors.glacierCyan,
                        backgroundColor: AppColors.bgSurface,
                        side: BorderSide(
                          color: _selectedPriority == entry.$1
                              ? AppColors.glacierCyan
                              : AppColors.borderColor,
                        ),
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: _selectedPriority == entry.$1
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _selectedPriority == entry.$1
                              ? AppColors.obsidian
                              : AppColors.textSecondary,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedPriority = entry.$1),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              AlertBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_grievances.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.inbox_outlined,
                        size: 36, color: AppColors.textMuted),
                    const SizedBox(height: 10),
                    const Text(
                      "You haven't submitted any grievances yet.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () async {
                        await context.push('/employee/new');
                        if (mounted) _loadGrievances();
                      },
                      child: const Text('Submit Your First Grievance'),
                    ),
                  ],
                ),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: const Text(
                  'No grievances match your search or priority filter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ...filtered.asMap().entries.map(
                    (entry) => StaggeredFadeSlide(
                      index: entry.key,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GrievanceCard(
                          grievance: entry.value,
                          onTap: () async {
                            await context
                                .push('/employee/grievances/${entry.value.id}');
                            if (mounted) _loadGrievances();
                          },
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
