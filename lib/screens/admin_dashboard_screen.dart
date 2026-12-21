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

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  AdminDashboardStats? _stats;
  List<Grievance> _grievances = const [];
  List<Category> _categories = const [];
  List<Department> _departments = const [];

  String _statusFilter = '';
  int? _categoryFilter;
  int? _departmentFilter;
  bool _overdueOnly = false;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final admin = ref.read(adminServiceProvider);
      final results = await Future.wait([
        admin.getDashboardStats(),
        admin.getCategories(),
        admin.getDepartments(),
        admin.getGrievances(
          status: _statusFilter,
          categoryId: _categoryFilter,
          departmentId: _departmentFilter,
          overdueOnly: _overdueOnly,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as AdminDashboardStats;
        _categories = results[1] as List<Category>;
        _departments = results[2] as List<Department>;
        _grievances = results[3] as List<Grievance>;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _applyFilters() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ref
          .read(adminServiceProvider)
          .getGrievances(
            status: _statusFilter,
            categoryId: _categoryFilter,
            departmentId: _departmentFilter,
            overdueOnly: _overdueOnly,
          );
      if (!mounted) return;
      setState(() => _grievances = items);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _resetFilters() {
    setState(() {
      _statusFilter = '';
      _categoryFilter = null;
      _departmentFilter = null;
      _overdueOnly = false;
    });
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;
    final stats = _stats;

    return AppShell(
      title: 'Admin Queue',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadAll,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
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
                    child: const Text(
                      'ADMIN CONSOLE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: AppColors.glacierCyan,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${user?.companyName ?? 'Company'} — Grievance Queue',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap any stat card below to filter the queue',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.iceMist.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/admin/manage'),
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Manage Departments, Categories & Users'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (stats != null)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.85,
                children: [
                  KpiStatCard(
                    label: 'Total',
                    value: stats.total,
                    accentColor: AppColors.obsidian,
                    icon: Icons.inbox_outlined,
                    isSelected: _statusFilter.isEmpty && !_overdueOnly,
                    onTap: _resetFilters,
                  ),
                  KpiStatCard(
                    label: 'Submitted',
                    value: stats.submitted,
                    accentColor: AppColors.steelGray,
                    icon: Icons.mark_email_unread_outlined,
                    isSelected: _statusFilter == 'SUBMITTED' && !_overdueOnly,
                    onTap: () {
                      setState(() {
                        _overdueOnly = false;
                        _statusFilter = _statusFilter == 'SUBMITTED'
                            ? ''
                            : 'SUBMITTED';
                      });
                      _applyFilters();
                    },
                  ),
                  KpiStatCard(
                    label: 'In Review',
                    value: stats.inReview,
                    accentColor: AppColors.warning,
                    icon: Icons.visibility_outlined,
                    isSelected: _statusFilter == 'IN_REVIEW' && !_overdueOnly,
                    onTap: () {
                      setState(() {
                        _overdueOnly = false;
                        _statusFilter = _statusFilter == 'IN_REVIEW'
                            ? ''
                            : 'IN_REVIEW';
                      });
                      _applyFilters();
                    },
                  ),
                  KpiStatCard(
                    label: 'In Progress',
                    value: stats.inProgress,
                    accentColor: AppColors.glacierCyan,
                    icon: Icons.autorenew,
                    isSelected: _statusFilter == 'IN_PROGRESS' && !_overdueOnly,
                    onTap: () {
                      setState(() {
                        _overdueOnly = false;
                        _statusFilter = _statusFilter == 'IN_PROGRESS'
                            ? ''
                            : 'IN_PROGRESS';
                      });
                      _applyFilters();
                    },
                  ),
                  KpiStatCard(
                    label: 'Pending',
                    value: stats.pending,
                    accentColor: AppColors.warning,
                    icon: Icons.hourglass_empty,
                  ),
                  KpiStatCard(
                    label: 'Overdue',
                    value: stats.overdue,
                    accentColor: AppColors.danger,
                    icon: Icons.warning_amber_rounded,
                    isSelected: _overdueOnly,
                    onTap: () {
                      setState(() {
                        _statusFilter = '';
                        _overdueOnly = !_overdueOnly;
                      });
                      _applyFilters();
                    },
                  ),
                  KpiStatCard(
                    label: 'Resolved',
                    value: stats.resolved,
                    accentColor: AppColors.successAccent,
                    badgeBackground: AppColors.successSoft,
                    icon: Icons.check_circle_outline,
                    isSelected: _statusFilter == 'RESOLVED' && !_overdueOnly,
                    onTap: () {
                      setState(() {
                        _overdueOnly = false;
                        _statusFilter = _statusFilter == 'RESOLVED'
                            ? ''
                            : 'RESOLVED';
                      });
                      _applyFilters();
                    },
                  ),
                ],
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _statusFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('All Statuses')),
                      DropdownMenuItem(
                        value: 'SUBMITTED',
                        child: Text('SUBMITTED'),
                      ),
                      DropdownMenuItem(
                        value: 'IN_REVIEW',
                        child: Text('IN_REVIEW'),
                      ),
                      DropdownMenuItem(
                        value: 'IN_PROGRESS',
                        child: Text('IN_PROGRESS'),
                      ),
                      DropdownMenuItem(
                        value: 'RESOLVED',
                        child: Text('RESOLVED'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _statusFilter = v ?? ''),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int?>(
                          initialValue: _categoryFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All Categories'),
                            ),
                            ..._categories.map(
                              (c) => DropdownMenuItem<int?>(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _categoryFilter = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int?>(
                          initialValue: _departmentFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Department',
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All Departments'),
                            ),
                            ..._departments.map(
                              (d) => DropdownMenuItem<int?>(
                                value: d.id,
                                child: Text(d.name),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _departmentFilter = v),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _overdueOnly,
                    onChanged: (v) => setState(() => _overdueOnly = v),
                    title: const Text(
                      'Overdue Only',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading ? null : _resetFilters,
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _loading ? null : _applyFilters,
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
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
                child: const Text(
                  'No grievances found for the selected filters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ..._grievances.asMap().entries.map(
                (entry) => StaggeredFadeSlide(
                  index: entry.key,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GrievanceCard(
                      grievance: entry.value,
                      showSubmitter: true,
                      onTap: () async {
                        await context.push(
                          '/admin/grievances/${entry.value.id}',
                        );
                        if (mounted) _loadAll();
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
