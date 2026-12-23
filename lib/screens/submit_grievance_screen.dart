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

/// Single-page grievance submission form with large, readable typography
/// and a scalable category dropdown.
class SubmitGrievanceScreen extends ConsumerStatefulWidget {
  const SubmitGrievanceScreen({super.key});

  @override
  ConsumerState<SubmitGrievanceScreen> createState() =>
      _SubmitGrievanceScreenState();
}

class _SubmitGrievanceScreenState extends ConsumerState<SubmitGrievanceScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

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

  Category? get _selectedCategory {
    if (_selectedCategoryId == null) return null;
    return _categories
        .where((c) => c.id == _selectedCategoryId)
        .firstOrNull;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _error = null);

    if (_selectedCategoryId == null || _selectedDepartmentId == null) {
      setState(() => _error = l10n.selectCatAndDeptError);
      return;
    }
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

    setState(() => _submitting = true);
    try {
      final service = ref.read(grievanceServiceProvider);
      final created = await service.createGrievance(
        categoryId: _selectedCategoryId!,
        departmentId: _selectedDepartmentId!,
        title: subj,
        description: desc,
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
      context.pushReplacement('/employee/grievances/${created.id}');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isHindi = Localizations.localeOf(context).languageCode == 'hi';
    final selectedCat = _selectedCategory;

    final priorities = [
      ('LOW', isHindi ? 'कम' : 'Low', AppColors.stageResolved),
      ('MEDIUM', isHindi ? 'मध्यम' : 'Medium', AppColors.stageProgress),
      ('HIGH', isHindi ? 'उच्च' : 'High', AppColors.stageReview),
      ('URGENT', isHindi ? 'अत्यावश्यक' : 'Urgent', AppColors.stageOverdue),
    ];

    return AppShell(
      title: l10n.submitGrievanceTitle,
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isHindi
                                    ? 'शिकायत विवरण भरें'
                                    : 'New Grievance Form',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/employee'),
                              child: Text(
                                l10n.cancel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_error != null) ...[
                          AlertBanner(message: _error!),
                          const SizedBox(height: 12),
                        ],

                        // Read-only HR department badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgSurface,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(color: AppColors.borderColor),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.business_rounded,
                                color: AppColors.cobaltBlue,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${l10n.departmentLabel.replaceAll(' *', '')}: ',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _hrDepartment?.name ?? 'HR',
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.lock_outline,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Main form card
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
                              // Category Dropdown
                              _FormLabel(l10n.categoryLabel),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<int>(
                                key: ValueKey('cat_$_selectedCategoryId'),
                                initialValue: _selectedCategoryId,
                                isExpanded: true,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  hintText: isHindi
                                      ? 'श्रेणी चुनें'
                                      : 'Select a category',
                                ),
                                items: _categories
                                    .map(
                                      (cat) => DropdownMenuItem<int>(
                                        value: cat.id,
                                        child: Text(
                                          cat.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  setState(() => _selectedCategoryId = value);
                                },
                              ),
                              if (selectedCat != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  l10n.defaultSlaHours(
                                    selectedCat.defaultSlaHours,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),

                              // Subject
                              _FormLabel(l10n.subjectLabel),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _titleController,
                                maxLength: 200,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: l10n.subjectHint,
                                  hintStyle: const TextStyle(fontSize: 16),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Description
                              _FormLabel(l10n.descriptionLabel),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _descriptionController,
                                minLines: 4,
                                maxLines: 8,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  height: 1.45,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: isHindi
                                      ? 'समस्या का विस्तार से वर्णन करें...'
                                      : 'Describe the issue in detail...',
                                  hintStyle: const TextStyle(fontSize: 16),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Priority
                              _FormLabel(l10n.priorityLabel),
                              const SizedBox(height: 10),
                              GridView.count(
                                crossAxisCount: 2,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 2.7,
                                children: priorities.map((p) {
                                  final selected = _selectedPriority == p.$1;
                                  return InkWell(
                                    onTap: () =>
                                        setState(() => _selectedPriority = p.$1),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? p.$3
                                            : AppColors.bgSurface,
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                        border: Border.all(
                                          color: selected
                                              ? p.$3
                                              : p.$3.withValues(alpha: 0.45),
                                          width: 1.6,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        p.$2,
                                        style: TextStyle(
                                          fontSize: 15.5,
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
                        ),
                        const SizedBox(height: 14),

                        // Attachment card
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
                              _FormLabel(l10n.attachmentLabel),
                              const SizedBox(height: 12),
                              if (_selectedFile == null)
                                SizedBox(
                                  height: 54,
                                  child: OutlinedButton.icon(
                                    onPressed: _pickFile,
                                    icon: const Icon(
                                      Icons.upload_file_rounded,
                                      size: 23,
                                    ),
                                    label: Text(
                                      l10n.chooseFile,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.insert_drive_file_rounded,
                                      color: AppColors.cobaltBlue,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${_selectedFile!.name} (${(_selectedFileSize / (1024 * 1024)).toStringAsFixed(2)} MB)',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => setState(() {
                                        _selectedFile = null;
                                        _selectedFileSize = 0;
                                      }),
                                      child: Text(
                                        l10n.removeLabel,
                                        style: const TextStyle(
                                          color: AppColors.danger,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky bottom Submit button
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  decoration: const BoxDecoration(
                    color: AppColors.bgSurface,
                    border: Border(
                      top: BorderSide(color: AppColors.borderColor),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.abyssNavy,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 20),
                      iconAlignment: IconAlignment.end,
                      label: Text(
                        l10n.submit,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}
