import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/auth_models.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../services/websocket_service.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/status_badges.dart';

/// Single shared, role-aware grievances list screen used by Employees,
/// Admins, and Super Admins.
///
/// Any UI or filter improvement here automatically applies to all roles.
class GrievancesListScreen extends ConsumerStatefulWidget {
  const GrievancesListScreen({super.key, this.initialFilter = 'ALL'});

  final String initialFilter;

  @override
  ConsumerState<GrievancesListScreen> createState() =>
      _GrievancesListScreenState();
}

class _GrievancesListScreenState extends ConsumerState<GrievancesListScreen> {
  static const int _pageSize = 10;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  List<Grievance> _grievances = const [];
  List<Category> _categories = const [];
  List<Department> _departments = const [];

  late String _filter;
  String _selectedPriority = '';
  int? _categoryFilter;
  int? _departmentFilter;
  int _currentPage = 1;

  bool _loading = true;
  String? _error;
  StreamSubscription<DashboardRefreshEvent>? _dashboardSub;
  StreamSubscription<void>? _syncSub;

  bool get _isAdmin {
    final role = ref.read(authStateProvider).user?.role;
    return role == UserRole.admin || role == UserRole.superAdmin;
  }

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter.toUpperCase();
    _loadData();
    final ws = ref.read(webSocketServiceProvider);
    _syncSub = ws.reconnectSyncStream.listen((_) {
      if (mounted) _loadData();
    });
    if (_isAdmin) {
      _dashboardSub = ws.dashboardRefreshStream.listen((_) {
        if (mounted) _loadData();
      });
    }
  }

  @override
  void didUpdateWidget(covariant GrievancesListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      setState(() => _filter = widget.initialFilter.toUpperCase());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _dashboardSub?.cancel();
    _syncSub?.cancel();
    super.dispose();
  }

  void _goToPage(int page, int totalPages) {
    final target = page.clamp(1, totalPages);
    if (target == _currentPage) return;
    setState(() => _currentPage = target);
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isAdmin) {
        final admin = ref.read(adminServiceProvider);
        final results = await Future.wait([
          admin.getGrievances(
            categoryId: _categoryFilter,
            departmentId: _departmentFilter,
          ),
          admin.getCategories(),
          admin.getDepartments(),
        ]);
        if (!mounted) return;
        setState(() {
          _grievances = results[0] as List<Grievance>;
          _categories = results[1] as List<Category>;
          _departments = results[2] as List<Department>;
          _currentPage = 1;
        });
      } else {
        final list = await ref.read(grievanceServiceProvider).getMyGrievances();
        if (!mounted) return;
        setState(() {
          _grievances = list;
          _currentPage = 1;
        });
      }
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
      final status = g.status.toUpperCase();
      switch (_filter) {
        case 'ACTIVE':
        case 'PENDING':
          if (status == 'RESOLVED' || status == 'CLOSED') return false;
        case 'RESOLVED':
          if (status != 'RESOLVED' && status != 'CLOSED') return false;
        case 'URGENT':
          if (g.priority != 'URGENT' && g.priority != 'HIGH') return false;
        case 'OVERDUE':
          if (!g.isOverdue) return false;
        case 'SUBMITTED':
          if (status != 'SUBMITTED') return false;
        case 'IN_REVIEW':
          if (status != 'IN_REVIEW') return false;
        case 'IN_PROGRESS':
          if (status != 'IN_PROGRESS') return false;
        default:
          break;
      }
      if (query.isEmpty) return true;
      return g.title.toLowerCase().contains(query) ||
          g.description.toLowerCase().contains(query) ||
          (g.ticketNumber ?? '').toLowerCase().contains(query) ||
          (g.categoryName ?? '').toLowerCase().contains(query) ||
          (g.departmentName ?? '').toLowerCase().contains(query) ||
          g.displaySubmitter.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';
    final isAdmin = _isAdmin;
    final filtered = _filteredGrievances;
    final totalPages = filtered.isEmpty
        ? 1
        : (filtered.length / _pageSize).ceil();
    final safePage = _currentPage.clamp(1, totalPages);
    final startIdx = (safePage - 1) * _pageSize;
    final endIdx = (startIdx + _pageSize).clamp(0, filtered.length);
    final pageItems = filtered.isEmpty
        ? const <Grievance>[]
        : filtered.sublist(startIdx, endIdx);

    final scopeChips = isAdmin
        ? [
            ('ALL', l10n.all, AppColors.abyssNavy),
            (
              'SUBMITTED',
              isHindi ? 'प्राप्त' : 'Received',
              AppColors.stageReceived,
            ),
            (
              'IN_REVIEW',
              isHindi ? 'समीक्षा' : 'Reviewing',
              AppColors.stageReview,
            ),
            (
              'IN_PROGRESS',
              isHindi ? 'प्रगति पर' : 'In Progress',
              AppColors.stageProgress,
            ),
            ('PENDING', l10n.openLabel, AppColors.stageReview),
            ('OVERDUE', isHindi ? 'अतिदेय' : 'Overdue', AppColors.stageOverdue),
            ('RESOLVED', l10n.resolvedLabel, AppColors.stageResolved),
          ]
        : [
            ('ALL', l10n.all, AppColors.abyssNavy),
            ('ACTIVE', l10n.openLabel, AppColors.stageReview),
            (
              'URGENT',
              isHindi ? 'अत्यावश्यक' : 'Urgent',
              AppColors.stageOverdue,
            ),
            ('RESOLVED', l10n.resolvedLabel, AppColors.stageResolved),
          ];

    return AppShell(
      title: isAdmin
          ? (isHindi ? 'शिकायत कतार' : 'Grievance Queue')
          : l10n.myGrievances,
      actions: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l10n.refresh,
          onPressed: _loading ? null : _loadData,
          icon: const Icon(Icons.refresh),
        ),
      ],
      floatingActionButton: isAdmin
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.abyssNavy,
              foregroundColor: AppColors.skyBlue,
              shape: const StadiumBorder(),
              onPressed: () async {
                await context.push('/employee/new');
                if (mounted) _loadData();
              },
              icon: const Icon(Icons.add),
              label: Text(
                l10n.newGrievance,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(16, 12, 16, isAdmin ? 28 : 92),
          children: [
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => context.go(isAdmin ? '/admin' : '/employee'),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l10n.back),
                ),
                const Spacer(),
                Text(
                  filtered.length > _pageSize
                      ? '${startIdx + 1}–$endIdx / ${filtered.length}'
                      : '${filtered.length} / ${_grievances.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() => _currentPage = 1),
              decoration: InputDecoration(
                hintText: isHindi
                    ? 'टिकट, विषय या श्रेणी खोजें...'
                    : 'Search ticket, subject, category...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _currentPage = 1);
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
                    color: AppColors.cobaltBlue,
                    width: 1.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Catchy color-coded scope filter pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: scopeChips.map((chip) {
                  final selected = _filter == chip.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(chip.$2),
                      selected: selected,
                      selectedColor: chip.$3,
                      backgroundColor: AppColors.bgSurface,
                      side: BorderSide(
                        color: selected
                            ? chip.$3
                            : chip.$3.withValues(alpha: 0.35),
                      ),
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : chip.$3,
                      ),
                      onSelected: (_) => setState(() {
                        _filter = chip.$1;
                        _currentPage = 1;
                      }),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            // Priority filter pills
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
                        selectedColor: AppColors.skyBlue,
                        backgroundColor: AppColors.bgSurface,
                        side: BorderSide(
                          color: _selectedPriority == entry.$1
                              ? AppColors.skyBlue
                              : AppColors.borderColor,
                        ),
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: _selectedPriority == entry.$1
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _selectedPriority == entry.$1
                              ? AppColors.abyssNavy
                              : AppColors.textSecondary,
                        ),
                        onSelected: (_) => setState(() {
                          _selectedPriority = entry.$1;
                          _currentPage = 1;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            // Admin-only Category & Department filters
            if (isAdmin &&
                (_categories.isNotEmpty || _departments.isNotEmpty)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      key: ValueKey('list_cat_$_categoryFilter'),
                      initialValue: _categoryFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('All'),
                        ),
                        ..._categories.map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        setState(() => _categoryFilter = v);
                        _loadData();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      key: ValueKey('list_dept_$_departmentFilter'),
                      initialValue: _departmentFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Department',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('All'),
                        ),
                        ..._departments.map(
                          (d) => DropdownMenuItem<int?>(
                            value: d.id,
                            child: Text(d.name),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        setState(() => _departmentFilter = v);
                        _loadData();
                      },
                    ),
                  ),
                ],
              ),
            ],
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
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      size: 38,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.noGrievancesTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (!isAdmin) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.noGrievancesSubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Text(
                  isHindi
                      ? 'आपकी खोज या फ़िल्टर से कोई शिकायत नहीं मिली।'
                      : 'No grievances match your search or filter.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              )
            else ...[
              ...pageItems.asMap().entries.map(
                (entry) => StaggeredFadeSlide(
                  index: entry.key,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GrievanceCard(
                      grievance: entry.value,
                      showSubmitter: isAdmin,
                      onTap: () async {
                        final path = isAdmin
                            ? '/admin/grievances/${entry.value.id}'
                            : '/employee/grievances/${entry.value.id}';
                        await context.push(path);
                        if (mounted) _loadData();
                      },
                    ),
                  ),
                ),
              ),
              if (totalPages > 1) ...[
                const SizedBox(height: 6),
                _PaginationBar(
                  currentPage: safePage,
                  totalPages: totalPages,
                  isHindi: isHindi,
                  onPrev: safePage > 1
                      ? () => _goToPage(safePage - 1, totalPages)
                      : null,
                  onNext: safePage < totalPages
                      ? () => _goToPage(safePage + 1, totalPages)
                      : null,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.isHindi,
    this.onPrev,
    this.onNext,
  });

  final int currentPage;
  final int totalPages;
  final bool isHindi;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: onPrev,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 40),
            ),
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: Text(
              isHindi ? 'पिछला' : 'Prev',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(
              isHindi
                  ? 'पृष्ठ $currentPage / $totalPages'
                  : 'Page $currentPage of $totalPages',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: onNext,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 40),
            ),
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            iconAlignment: IconAlignment.end,
            label: Text(
              isHindi ? 'अगला' : 'Next',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
