import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/status_badges.dart';

class SuperAdminScreen extends ConsumerStatefulWidget {
  const SuperAdminScreen({super.key});

  @override
  ConsumerState<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

class _SuperAdminScreenState extends ConsumerState<SuperAdminScreen> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _maxEmployeesCtrl = TextEditingController(text: '100');
  String _planType = 'STARTER';

  List<Company> _companies = const [];
  bool _loading = true;
  bool _creating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _maxEmployeesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCompanies() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(superAdminServiceProvider).getCompanies();
      if (!mounted) return;
      setState(() => _companies = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createCompany() async {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim();
    final maxEmployees = int.tryParse(_maxEmployeesCtrl.text.trim());

    if (name.isEmpty) {
      setState(() => _error = 'Company name is required.');
      return;
    }
    if (code.isEmpty) {
      setState(() => _error = 'Company code is required.');
      return;
    }
    if (maxEmployees == null || maxEmployees < 1) {
      setState(() => _error = 'Max employees must be an integer >= 1.');
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      await ref
          .read(superAdminServiceProvider)
          .createCompany(
            name: name,
            code: code,
            planType: _planType,
            maxEmployees: maxEmployees,
          );
      _nameCtrl.clear();
      _codeCtrl.clear();
      _maxEmployeesCtrl.text = '100';
      setState(() => _planType = 'STARTER');
      await _loadCompanies();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Platform Governance',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadCompanies,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshIndicator(
        onRefresh: _loadCompanies,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Super Admin — Tenant Companies',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.push('/admin'),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Open Admin Portal'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              AlertBanner(message: _error!),
              const SizedBox(height: 14),
            ],
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Onboard New Company',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      hintText: 'Company Name *',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _codeCtrl,
                    maxLength: 50,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Company Code * (e.g. DEMO_BPL)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _planType,
                          decoration: const InputDecoration(
                            labelText: 'Plan Type *',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'STARTER',
                              child: Text('STARTER'),
                            ),
                            DropdownMenuItem(
                              value: 'GROWTH',
                              child: Text('GROWTH'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _planType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _maxEmployeesCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Max Employees *',
                            hintText: '100',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _creating ? null : _createCompany,
                    child: Text(_creating ? 'Onboarding...' : 'Create Company'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_companies.isEmpty)
              const Center(
                child: Text(
                  'No companies onboarded yet.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              )
            else
              ..._companies.map(
                (c) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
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
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if ((c.code ?? '').isNotEmpty ||
                                (c.planType ?? '').isNotEmpty ||
                                c.maxEmployees != null)
                              Text(
                                [
                                  if ((c.code ?? '').isNotEmpty)
                                    'Code: ${c.code}',
                                  if ((c.planType ?? '').isNotEmpty)
                                    'Plan: ${c.planType}',
                                  if (c.maxEmployees != null)
                                    'Max: ${c.maxEmployees}',
                                ].join(' · '),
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
                                .read(superAdminServiceProvider)
                                .toggleCompanyStatus(c.id, !c.isActive);
                            await _loadCompanies();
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
        ),
      ),
    );
  }
}
