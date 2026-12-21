import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/status_badges.dart';

class EmployeeGrievancesScreen extends ConsumerStatefulWidget {
  const EmployeeGrievancesScreen({super.key, this.initialFilter = 'ALL'});

  final String initialFilter;

  @override
  ConsumerState<EmployeeGrievancesScreen> createState() =>
      _EmployeeGrievancesScreenState();
}

class _EmployeeGrievancesScreenState
    extends ConsumerState<EmployeeGrievancesScreen> {
  final _searchController = TextEditingController();
  List<Grievance> _grievances = const [];
  bool _loading = true;
  String? _error;
  String _selectedPriority = '';
  late String _kpiFilter;

  @override
  void initState() {
    super.initState();
    _kpiFilter = widget.initialFilter;
    _loadGrievances();
  }

  @override
  void didUpdateWidget(covariant EmployeeGrievancesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      setState(() => _kpiFilter = widget.initialFilter);
    }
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

  List<Grievance> get _filteredGrievances {
    final query = _searchController.text.trim().toLowerCase();
    return _grievances.where((g) {
      if (_selectedPriority.isNotEmpty &&
          g.priority.toUpperCase() != _selectedPriority) {
        return false;
      }
      if (_kpiFilter == 'ACTIVE' &&
          (g.status == 'RESOLVED' || g.status == 'CLOSED')) {
        return false;
      }
      if (_kpiFilter == 'RESOLVED' &&
          g.status != 'RESOLVED' &&
          g.status != 'CLOSED') {
        return false;
      }
      if (_kpiFilter == 'URGENT' &&
          g.priority != 'URGENT' &&
          g.priority != 'HIGH') {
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
    final l10n = AppLocalizations.of(context);
    final filtered = _filteredGrievances;

    return AppShell(
      title: l10n.myGrievances,
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l10n.refresh,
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
        label: Text(
          l10n.newGrievance,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadGrievances,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          children: [
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/employee'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l10n.back),
                ),
                const Spacer(),
                Text(
                  '${filtered.length} / ${_grievances.length}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search ticket, subject, category...',
                prefixIcon: const Icon(Icons.search, size: 19),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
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
                    color: AppColors.glacierCyan,
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Status / KPI scope filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in [
                    ('ALL', l10n.all),
                    ('ACTIVE', l10n.openLabel),
                    ('URGENT', 'High / Urgent'),
                    ('RESOLVED', l10n.resolvedLabel),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _kpiFilter == entry.$1,
                        selectedColor: AppColors.obsidian,
                        backgroundColor: AppColors.bgSurface,
                        side: BorderSide(
                          color: _kpiFilter == entry.$1
                              ? AppColors.obsidian
                              : AppColors.borderColor,
                        ),
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: _kpiFilter == entry.$1
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _kpiFilter == entry.$1
                              ? AppColors.iceMist
                              : AppColors.textSecondary,
                        ),
                        onSelected: (_) =>
                            setState(() => _kpiFilter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Priority filter chips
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
                  ])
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
                    const Icon(
                      Icons.inbox_outlined,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.noGrievancesTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.noGrievancesSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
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
                  'No grievances match your search or filter.',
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
                        await context.push(
                          '/employee/grievances/${entry.value.id}',
                        );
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
