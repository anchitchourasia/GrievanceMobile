import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/status_badges.dart';

class AdminManageScreen extends ConsumerStatefulWidget {
  const AdminManageScreen({super.key});

  @override
  ConsumerState<AdminManageScreen> createState() => _AdminManageScreenState();
}

class _AdminManageScreenState extends ConsumerState<AdminManageScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<Department> _departments = const [];
  List<Category> _categories = const [];
  List<ManagedUser> _users = const [];

  bool _loading = true;
  String? _error;

  final _deptNameCtrl = TextEditingController();
  final _catNameCtrl = TextEditingController();
  final _catSlaCtrl = TextEditingController(text: '48');

  final _userNameCtrl = TextEditingController();
  final _userEmailCtrl = TextEditingController();
  final _userMobileCtrl = TextEditingController();
  String _userRole = 'EMPLOYEE';
  int? _userDeptId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _deptNameCtrl.dispose();
    _catNameCtrl.dispose();
    _catSlaCtrl.dispose();
    _userNameCtrl.dispose();
    _userEmailCtrl.dispose();
    _userMobileCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final admin = ref.read(adminServiceProvider);
      final results = await Future.wait([
        admin.getDepartments(),
        admin.getCategories(),
        admin.getUsers(),
      ]);
      if (!mounted) return;
      final depts = results[0] as List<Department>;
      setState(() {
        _departments = depts;
        _categories = results[1] as List<Category>;
        _users = results[2] as List<ManagedUser>;
        if (_userDeptId == null && depts.isNotEmpty) {
          _userDeptId = depts.first.id;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createDepartment() async {
    final name = _deptNameCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      await ref.read(adminServiceProvider).createDepartment(name);
      _deptNameCtrl.clear();
      await _loadAll();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _createCategory() async {
    final name = _catNameCtrl.text.trim();
    final sla = int.tryParse(_catSlaCtrl.text.trim()) ?? 48;
    if (name.isEmpty) return;
    try {
      await ref
          .read(adminServiceProvider)
          .createCategory(name: name, defaultSlaHours: sla);
      _catNameCtrl.clear();
      _catSlaCtrl.text = '48';
      await _loadAll();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _createUser() async {
    final fullName = _userNameCtrl.text.trim();
    final email = _userEmailCtrl.text.trim();
    final mobile = _userMobileCtrl.text.trim();
    if (fullName.isEmpty || email.isEmpty || mobile.isEmpty) return;
    try {
      await ref
          .read(adminServiceProvider)
          .createUser(
            fullName: fullName,
            email: email,
            mobile: mobile,
            role: _userRole,
            departmentId: _userDeptId,
          );
      _userNameCtrl.clear();
      _userEmailCtrl.clear();
      _userMobileCtrl.clear();
      await _loadAll();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Master Data & Users',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadAll,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: Column(
        children: [
          Container(
            color: AppColors.bgSurface,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => context.go('/admin'),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back to Admin Queue'),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  indicatorColor: AppColors.primary,
                  tabs: const [
                    Tab(text: 'Departments'),
                    Tab(text: 'Categories'),
                    Tab(text: 'Employees & Admins'),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: AlertBanner(message: _error!),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildDepartmentsTab(),
                      _buildCategoriesTab(),
                      _buildUsersTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _deptNameCtrl,
                  decoration: const InputDecoration(
                    hintText: 'New department name',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _createDepartment,
                child: const Text('Add'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ..._departments.map(
          (d) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    d.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                buildActiveBadge(d.isActive),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(adminServiceProvider)
                          .toggleDepartmentStatus(d.id, !d.isActive);
                      await _loadAll();
                    } on ApiException catch (e) {
                      if (mounted) setState(() => _error = e.message);
                    }
                  },
                  child: Text(d.isActive ? 'Deactivate' : 'Activate'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _catNameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Category name',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _catSlaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'SLA (hrs)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _createCategory,
                child: const Text('Add Category'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ..._categories.map(
          (c) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Default SLA: ${c.defaultSlaHours} hrs',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                buildActiveBadge(c.isActive),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(adminServiceProvider)
                          .toggleCategoryStatus(c.id, !c.isActive);
                      await _loadAll();
                    } on ApiException catch (e) {
                      if (mounted) setState(() => _error = e.message);
                    }
                  },
                  child: Text(c.isActive ? 'Deactivate' : 'Activate'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                'Add Employee / Admin',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _userNameCtrl,
                decoration: const InputDecoration(hintText: 'Full Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _userEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _userMobileCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Mobile Number'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _userRole,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(
                          value: 'EMPLOYEE',
                          child: Text('EMPLOYEE'),
                        ),
                        DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN')),
                      ],
                      onChanged: (v) =>
                          setState(() => _userRole = v ?? 'EMPLOYEE'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int?>(
                      initialValue: _userDeptId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Department',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('None'),
                        ),
                        ..._departments.map(
                          (d) => DropdownMenuItem<int?>(
                            value: d.id,
                            child: Text(d.name),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _userDeptId = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _createUser,
                child: const Text('Create User'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ..._users.map(
          (u) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.fullName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${u.email} · ${u.mobile}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${u.role}${u.departmentName != null ? ' · ${u.departmentName}' : ''}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                buildActiveBadge(u.isActive),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(adminServiceProvider)
                          .toggleUserStatus(u.id, !u.isActive);
                      await _loadAll();
                    } on ApiException catch (e) {
                      if (mounted) setState(() => _error = e.message);
                    }
                  },
                  child: Text(u.isActive ? 'Deactivate' : 'Activate'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
