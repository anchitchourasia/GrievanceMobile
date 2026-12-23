import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/status_badges.dart';

/// Elderly- and low-literacy-friendly 3-step guided complaint submission wizard.
class SubmitGrievanceScreen extends ConsumerStatefulWidget {
  const SubmitGrievanceScreen({super.key});

  @override
  ConsumerState<SubmitGrievanceScreen> createState() =>
      _SubmitGrievanceScreenState();
}

class _SubmitGrievanceScreenState extends ConsumerState<SubmitGrievanceScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _step = 0; // 0: Category, 1: Details + Priority, 2: Proof & Send
  Department? _hrDepartment;
  List<Category> _categories = const [];
  int? _selectedCategoryId;
  int? _selectedDepartmentId;
  String _selectedPriority = 'MEDIUM';
  String _selectedLanguage = 'en-IN';

  PlatformFile? _selectedFile;
  int _selectedFileSize = 0;
  bool _loadingMeta = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedLanguage = ref.read(localeProvider).languageCode == 'hi'
        ? 'hi-IN'
        : 'en-IN';
    _loadMetadata();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadMetadata() async {
    setState(() {
      _loadingMeta = true;
      _error = null;
    });
    try {
      final service = ref.read(grievanceServiceProvider);
      final results = await Future.wait([
        service.getActiveDepartments(),
        service.getActiveCategories(),
      ]);
      if (!mounted) return;
      final depts = results[0] as List<Department>;
      final cats = results[1] as List<Category>;
      final hrDept =
          depts.where((d) => d.name.trim().toUpperCase() == 'HR').firstOrNull ??
          depts
              .where(
                (d) =>
                    d.name.trim().toUpperCase().contains('HR') ||
                    d.name.trim().toUpperCase().contains('HUMAN RESOURCE'),
              )
              .firstOrNull ??
          depts.firstOrNull;
      setState(() {
        _hrDepartment = hrDept;
        _categories = cats;
        _selectedDepartmentId = hrDept?.id;
        if (cats.isNotEmpty) _selectedCategoryId = cats.first.id;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loadingMeta = false);
    }
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    final fileSize = await file.length() ?? 0;
    if (fileSize > AppConfig.maxAttachmentBytes) {
      if (!mounted) return;
      setState(() => _error = 'File "${file.name}" exceeds the 10 MB limit.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _selectedFile = file;
      _selectedFileSize = fileSize;
      _error = null;
    });
  }

  void _nextStep() {
    final l10n = AppLocalizations.of(context);
    setState(() => _error = null);
    if (_step == 0 && _selectedCategoryId == null) {
      setState(() => _error = l10n.selectCatAndDeptError);
      return;
    }
    if (_step == 1) {
      final subj = _titleController.text.trim();
      final desc = _descriptionController.text.trim();
      if (subj.isEmpty) {
        setState(() => _error = l10n.subjectRequired);
        return;
      }
      if (subj.length > 200) {
        setState(() => _error = l10n.subjectMaxLen);
        return;
      }
      if (desc.isEmpty) {
        setState(() => _error = l10n.descriptionRequired);
        return;
      }
    }
    setState(() => _step++);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_selectedCategoryId == null || _selectedDepartmentId == null) {
      setState(() => _error = l10n.selectCatAndDeptError);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final service = ref.read(grievanceServiceProvider);
      final created = await service.createGrievance(
        categoryId: _selectedCategoryId!,
        departmentId: _selectedDepartmentId!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        isAnonymous: false,
        language: _selectedLanguage,
        priority: _selectedPriority,
      );
      if (_selectedFile != null && _selectedFile!.path != null) {
        await service.uploadAttachment(
          grievanceId: created.id,
          filePath: _selectedFile!.path!,
          fileName: _selectedFile!.name,
        );
      }
      if (!mounted) return;
      context.go('/employee/grievances/${created.id}');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  IconData _iconForCategory(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('safe') || lower.contains('ppe')) {
      return Icons.health_and_safety_rounded;
    }
    if (lower.contains('pay') || lower.contains('salary')) {
      return Icons.payments_rounded;
    }
    if (lower.contains('harass') || lower.contains('conduct')) {
      return Icons.shield_rounded;
    }
    if (lower.contains('leave') || lower.contains('shift')) {
      return Icons.calendar_month_rounded;
    }
    if (lower.contains('it') || lower.contains('tech')) {
      return Icons.computer_rounded;
    }
    return Icons.assignment_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';
    final stepTitles = isHindi
        ? ['समस्या का प्रकार चुनें', 'अपनी बात बताएं', 'प्रमाण / दस्तावेज़']
        : ['What is the issue?', 'Tell us about it', 'Attachment / Proof'];

    return AppShell(
      title: l10n.submitGrievanceTitle,
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Wizard progress header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            isHindi
                                ? 'चरण ${_step + 1} / 3'
                                : 'STEP ${_step + 1} OF 3',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: AppColors.cobaltBlue,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.go('/employee'),
                            child: Text(l10n.cancel),
                          ),
                        ],
                      ),
                      Text(
                        stepTitles[_step],
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / 3,
                          minHeight: 7,
                          backgroundColor: AppColors.borderColor,
                          color: AppColors.cobaltBlue,
                        ),
                      ),
                    ],
                  ),
                ),

                // Step body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          AlertBanner(message: _error!),
                          const SizedBox(height: 12),
                        ],
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: KeyedSubtree(
                            key: ValueKey(_step),
                            child: _step == 0
                                ? _buildStep1(l10n, isHindi)
                                : (_step == 1
                                      ? _buildStep2(l10n, isHindi)
                                      : _buildStep3(l10n, isHindi)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Big elderly-friendly bottom navigation bar for wizard
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  decoration: const BoxDecoration(
                    color: AppColors.bgSurface,
                    border: Border(
                      top: BorderSide(color: AppColors.borderColor),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (_step > 0) ...[
                        SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _submitting
                                ? null
                                : () => setState(() => _step--),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: Text(l10n.back),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _submitting
                                ? null
                                : (_step < 2 ? _nextStep : _submit),
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.abyssNavy,
                                    ),
                                  )
                                : Icon(
                                    _step < 2
                                        ? Icons.arrow_forward_rounded
                                        : Icons.send_rounded,
                                  ),
                            iconAlignment: IconAlignment.end,
                            label: Text(
                              _step < 2
                                  ? (isHindi ? 'आगे बढ़ें' : 'Next')
                                  : l10n.submit,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStep1(AppLocalizations l10n, bool isHindi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Read-only HR badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Row(
            children: [
              const Icon(Icons.business_rounded, color: AppColors.cobaltBlue),
              const SizedBox(width: 10),
              Text(
                '${l10n.departmentLabel.replaceAll(' *', '')}: ',
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Text(
                  _hrDepartment?.name ?? 'HR',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.lock_outline,
                size: 16,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: _categories.map((cat) {
            final selected = cat.id == _selectedCategoryId;
            return InkWell(
              onTap: () => setState(() => _selectedCategoryId = cat.id),
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? AppColors.cobaltBlue : AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  border: Border.all(
                    color: selected
                        ? AppColors.cobaltBlue
                        : AppColors.borderColor,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _iconForCategory(cat.name),
                      size: 30,
                      color: selected ? Colors.white : AppColors.cobaltBlue,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      cat.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep2(AppLocalizations l10n, bool isHindi) {
    final priorities = [
      ('LOW', isHindi ? 'कम' : 'Low', AppColors.stageResolved),
      ('MEDIUM', isHindi ? 'मध्यम' : 'Medium', AppColors.stageProgress),
      ('HIGH', isHindi ? 'उच्च' : 'High', AppColors.stageReview),
      ('URGENT', isHindi ? 'अत्यावश्यक' : 'Urgent', AppColors.stageOverdue),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.subjectLabel,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _titleController,
            maxLength: 200,
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(hintText: l10n.subjectHint),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.descriptionLabel,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descriptionController,
            minLines: 4,
            maxLines: 7,
            style: const TextStyle(fontSize: 15.5),
            decoration: InputDecoration(hintText: l10n.descriptionHint),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.priorityLabel,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.8,
            children: priorities.map((p) {
              final selected = _selectedPriority == p.$1;
              return InkWell(
                onTap: () => setState(() => _selectedPriority = p.$1),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? p.$3 : AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: selected ? p.$3 : p.$3.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    p.$2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : p.$3,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(AppLocalizations l10n, bool isHindi) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Proof / Attachment card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.attachmentLabel,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              if (_selectedFile == null)
                SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.upload_file_rounded, size: 22),
                    label: Text(l10n.chooseFile),
                  ),
                )
              else
                Row(
                  children: [
                    const Icon(
                      Icons.insert_drive_file_rounded,
                      color: AppColors.cobaltBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_selectedFile!.name} (${(_selectedFileSize / (1024 * 1024)).toStringAsFixed(2)} MB)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _selectedFile = null;
                        _selectedFileSize = 0;
                      }),
                      child: Text(
                        l10n.removeLabel,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
