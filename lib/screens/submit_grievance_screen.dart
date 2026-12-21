import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/status_badges.dart';

class SubmitGrievanceScreen extends ConsumerStatefulWidget {
  const SubmitGrievanceScreen({super.key});

  @override
  ConsumerState<SubmitGrievanceScreen> createState() =>
      _SubmitGrievanceScreenState();
}

class _SubmitGrievanceScreenState extends ConsumerState<SubmitGrievanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  Department? _hrDepartment;
  List<Category> _categories = const [];
  int? _selectedDepartmentId;
  int? _selectedCategoryId;
  String _selectedPriority = 'MEDIUM';
  String _selectedLanguage = 'en-IN';
  bool _isAnonymous = false;

  PlatformFile? _selectedFile;
  int _selectedFileSize = 0;
  bool _loadingMeta = true;
  bool _submitting = false;
  bool _isListening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final appLang = ref.read(localeProvider).languageCode;
    _selectedLanguage = appLang == 'hi' ? 'hi-IN' : 'en-IN';
    _loadMetadata();
  }

  @override
  void dispose() {
    _speech.stop();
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

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => _isListening = false);
        }
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _isListening = false;
            _error = 'Voice input error: ${err.errorMsg}';
          });
        }
      },
    );

    if (!available) {
      if (mounted) {
        setState(
          () => _error =
              'Speech recognition is unavailable or microphone permission was denied.',
        );
      }
      return;
    }

    setState(() {
      _isListening = true;
      _error = null;
    });

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        partialResults: false,
        localeId: _selectedLanguage,
      ),
      onResult: (result) {
        if (result.finalResult && result.recognizedWords.isNotEmpty) {
          final current = _descriptionController.text.trim();
          final addition = result.recognizedWords.trim();
          setState(() {
            _descriptionController.text = current.isEmpty
                ? addition
                : '$current $addition';
            _isListening = false;
          });
        }
      },
    );
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;

    final fileSize = await file.length() ?? 0;
    if (fileSize > AppConfig.maxAttachmentBytes) {
      if (!mounted) return;
      setState(() {
        _error = 'File "${file.name}" exceeds the 10 MB limit.';
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _selectedFile = file;
      _selectedFileSize = fileSize;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null || _selectedDepartmentId == null) {
      setState(() => _error = 'Please select both a category and department.');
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
        title: _titleController.text,
        description: _descriptionController.text,
        isAnonymous: _isAnonymous,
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

  @override
  Widget build(BuildContext context) {
    final selectedCat = _categories
        .where((c) => c.id == _selectedCategoryId)
        .cast<Category?>()
        .firstOrNull;

    final l10n = AppLocalizations.of(context);
    return AppShell(
      title: l10n.submitGrievanceTitle,
      body: _loadingMeta
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => context.go('/employee'),
                          icon: const Icon(Icons.arrow_back, size: 18),
                          label: Text(l10n.backToMyGrievances),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                          Text(
                            l10n.categoryLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<int>(
                            initialValue: _selectedCategoryId,
                            isExpanded: true,
                            items: _categories
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c.id,
                                    child: Text(c.name),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedCategoryId = v),
                          ),
                          if (selectedCat != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              l10n.defaultSlaHours(selectedCat.defaultSlaHours),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Text(
                            l10n.departmentLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bgSubtle,
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                              border: Border.all(color: AppColors.borderColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _hrDepartment?.name ?? 'HR',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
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
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.priorityLabel,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedPriority,
                                      isExpanded: true,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'LOW',
                                          child: Text('LOW'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'MEDIUM',
                                          child: Text('MEDIUM'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'HIGH',
                                          child: Text('HIGH'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'URGENT',
                                          child: Text('URGENT'),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _selectedPriority = v ?? 'MEDIUM',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.languageLabel,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _selectedLanguage,
                                      isExpanded: true,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'en-IN',
                                          child: Text('English (India)'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'hi-IN',
                                          child: Text('Hindi (हिन्दी)'),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _selectedLanguage = v ?? 'en-IN',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.subjectLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _titleController,
                            maxLength: 200,
                            decoration: InputDecoration(
                              hintText: l10n.subjectHint,
                            ),
                            validator: (v) {
                              final trimmed = v?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return l10n.subjectRequired;
                              }
                              if (trimmed.length > 200) {
                                return l10n.subjectMaxLen;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n.descriptionLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _toggleVoiceInput,
                                icon: Icon(
                                  _isListening ? Icons.mic_off : Icons.mic,
                                  size: 16,
                                  color: _isListening
                                      ? AppColors.danger
                                      : AppColors.primary,
                                ),
                                label: Text(
                                  _isListening
                                      ? l10n.stopDictation
                                      : l10n.voiceInput(_selectedLanguage),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _isListening
                                        ? AppColors.danger
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          TextFormField(
                            controller: _descriptionController,
                            minLines: 4,
                            maxLines: 8,
                            decoration: InputDecoration(
                              hintText: l10n.descriptionHint,
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? l10n.descriptionRequired
                                : null,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.attachmentLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (_selectedFile == null)
                            OutlinedButton.icon(
                              onPressed: _pickFile,
                              icon: const Icon(Icons.attach_file, size: 18),
                              label: Text(l10n.chooseFile),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.bgSubtle,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.sm,
                                ),
                                border: Border.all(
                                  color: AppColors.borderColor,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.insert_drive_file_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${_selectedFile!.name} (${(_selectedFileSize / (1024 * 1024)).toStringAsFixed(2)} MB)',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(() {
                                      _selectedFile = null;
                                      _selectedFileSize = 0;
                                    }),
                                    child: const Text(
                                      'Remove',
                                      style: TextStyle(color: AppColors.danger),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 14),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _isAnonymous,
                            onChanged: (v) => setState(() => _isAnonymous = v),
                            title: Text(
                              l10n.submitAnonymously,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              l10n.submitAnonymouslySubtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: _submitting ? null : _submit,
                              child: _submitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.submitGrievanceBtn),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
