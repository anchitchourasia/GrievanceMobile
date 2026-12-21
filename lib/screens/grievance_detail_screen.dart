import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/auth_models.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';
import '../widgets/app_shell.dart';
import '../widgets/grievance_card.dart';
import '../widgets/grievance_chat_sheet.dart';
import '../widgets/status_badges.dart';
import 'assignment_confirmation_screen.dart';

class GrievanceDetailScreen extends ConsumerStatefulWidget {
  const GrievanceDetailScreen({
    super.key,
    required this.grievanceId,
    this.isAdminMode = false,
  });

  final int grievanceId;
  final bool isAdminMode;

  @override
  ConsumerState<GrievanceDetailScreen> createState() =>
      _GrievanceDetailScreenState();
}

class _GrievanceDetailScreenState extends ConsumerState<GrievanceDetailScreen> {
  final FlutterTts _tts = FlutterTts();

  Grievance? _grievance;
  bool _loading = true;
  bool _uploadingFile = false;
  String? _error;
  String? _speakingKey;

  // Admin controls state
  List<Department> _adminDepartments = const [];
  List<ManagedUser> _adminUsers = const [];
  int? _assignDepartmentId;
  int? _assignUserId;
  DateTime? _selectedSlaDueAt;
  bool _savingAdminAction = false;

  @override
  void initState() {
    super.initState();
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingKey = null);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speakingKey = null);
    });
    _loadData();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final grievance = await ref
          .read(grievanceServiceProvider)
          .getGrievanceById(widget.grievanceId);

      List<Department> depts = _adminDepartments;
      List<ManagedUser> users = _adminUsers;

      final currentUser = ref.read(authStateProvider).user;
      final canUseAdminControls =
          widget.isAdminMode &&
          currentUser != null &&
          (currentUser.role == UserRole.admin ||
              currentUser.role == UserRole.superAdmin);

      if (canUseAdminControls) {
        final adminService = ref.read(adminServiceProvider);
        final results = await Future.wait([
          adminService.getDepartments(),
          adminService.getUsers(),
        ]);
        depts = (results[0] as List<Department>)
            .where((d) => d.isActive)
            .toList();
        users = (results[1] as List<ManagedUser>)
            .where((u) => u.isActive)
            .toList();
      }

      final validDeptId = depts.any((d) => d.id == grievance.departmentId)
          ? grievance.departmentId
          : (depts.isNotEmpty ? depts.first.id : null);
      final validUserId = users.any((u) => u.id == grievance.assignedToUserId)
          ? grievance.assignedToUserId
          : (_assignUserId != null && users.any((u) => u.id == _assignUserId)
                ? _assignUserId
                : (users.isNotEmpty ? users.first.id : null));

      if (!mounted) return;
      setState(() {
        _grievance = grievance;
        _adminDepartments = depts;
        _adminUsers = users;
        _assignDepartmentId = validDeptId;
        _assignUserId = validUserId;
        if (grievance.slaDueAt != null && grievance.slaDueAt!.isNotEmpty) {
          _selectedSlaDueAt = DateTime.tryParse(grievance.slaDueAt!);
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleSpeak(String key, String text, String language) async {
    if (_speakingKey == key) {
      await _tts.stop();
      if (mounted) setState(() => _speakingKey = null);
      return;
    }
    await _tts.stop();
    await _tts.setLanguage(language.isNotEmpty ? language : 'en-IN');
    if (mounted) setState(() => _speakingKey = key);
    await _tts.speak(text);
  }

  Future<void> _uploadAttachment() async {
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
    if (file.path == null) return;

    setState(() {
      _uploadingFile = true;
      _error = null;
    });
    try {
      await ref
          .read(grievanceServiceProvider)
          .uploadAttachment(
            grievanceId: widget.grievanceId,
            filePath: file.path!,
            fileName: file.name,
          );
      await _loadData();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploadingFile = false);
    }
  }

  Future<void> _downloadAttachment(GrievanceAttachment att) async {
    try {
      final file = await ref
          .read(grievanceServiceProvider)
          .downloadAttachment(
            grievanceId: widget.grievanceId,
            attachmentId: att.id,
            fileName: att.displayName,
          );
      await OpenFilex.open(file.path);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _openDiscussionSheet(Grievance g) async {
    await _tts.stop();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (_) => GrievanceChatSheet(
        initialGrievance: g,
        isAdminMode: widget.isAdminMode,
        onGrievanceUpdated: () {
          if (mounted) _loadData();
        },
      ),
    );
    if (mounted) {
      await _loadData();
    }
  }

  bool get _isTicketAssigned {
    final g = _grievance;
    if (g == null) return false;
    return g.assignedToUserId != null ||
        (g.assignedToName != null && g.assignedToName!.isNotEmpty);
  }

  Future<void> _assignTicket() async {
    if (_assignDepartmentId == null || _assignUserId == null) return;
    final wasAlreadyAssigned = _isTicketAssigned;
    final selectedUser = _adminUsers.firstWhere(
      (u) => u.id == _assignUserId,
      orElse: () => ManagedUser(
        id: _assignUserId!,
        fullName: 'Selected Assignee',
        email: '',
        mobile: '',
        role: 'ADMIN',
        isActive: true,
      ),
    );
    final selectedDept = _adminDepartments.firstWhere(
      (d) => d.id == _assignDepartmentId,
      orElse: () => Department(
        id: _assignDepartmentId!,
        name: 'Department',
        isActive: true,
      ),
    );

    setState(() {
      _savingAdminAction = true;
      _error = null;
    });
    try {
      await ref
          .read(adminServiceProvider)
          .assignGrievance(
            grievanceId: widget.grievanceId,
            departmentId: _assignDepartmentId!,
            assignedToUserId: _assignUserId!,
          );
      await _loadData();
      if (!mounted) return;
      final g = _grievance;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => AssignmentConfirmationScreen(
            ticketLabel: g?.displayTicket ?? '#${widget.grievanceId}',
            grievanceTitle: g?.title ?? 'Grievance',
            assignedToName:
                (g?.assignedToName != null && g!.assignedToName!.isNotEmpty)
                ? g.assignedToName!
                : '${selectedUser.fullName} (${selectedUser.role})',
            departmentName:
                (g?.departmentName != null && g!.departmentName!.isNotEmpty)
                ? g.departmentName!
                : selectedDept.name,
            isReassignment: wasAlreadyAssigned,
          ),
        ),
      );
      if (mounted) {
        await _loadData();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _savingAdminAction = false);
    }
  }

  Future<void> _submitStatusOrSla({
    required String status,
    required String successMessage,
  }) async {
    setState(() {
      _savingAdminAction = true;
      _error = null;
    });
    try {
      final slaFormatted = _selectedSlaDueAt == null
          ? null
          : DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(_selectedSlaDueAt!);
      await ref
          .read(adminServiceProvider)
          .updateGrievanceStatus(
            grievanceId: widget.grievanceId,
            status: status,
            slaDueAt: slaFormatted,
          );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(successMessage)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _savingAdminAction = false);
    }
  }

  Future<void> _pickSlaDateTime() async {
    final now = DateTime.now();
    final initial = _selectedSlaDueAt ?? now.add(const Duration(days: 2));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _selectedSlaDueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = _grievance;

    return AppShell(
      title: g != null ? g.displayTicket : 'Grievance Detail',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _loadData,
          icon: const Icon(Icons.refresh),
        ),
      ],
      floatingActionButton: g == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.obsidian,
              foregroundColor: AppColors.glacierCyan,
              shape: const StadiumBorder(),
              onPressed: () => _openDiscussionSheet(g),
              icon: const Icon(Icons.forum_outlined),
              label: Text(
                g.replies.isEmpty
                    ? 'Discussion'
                    : 'Discussion (${g.replies.length})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : g == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) AlertBanner(message: _error!),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => context.go(
                        widget.isAdminMode ? '/admin' : '/employee',
                      ),
                      child: Text(
                        widget.isAdminMode
                            ? 'Back to Admin Queue'
                            : 'Back to My Grievances',
                      ),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                children: [
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => context.go(
                          widget.isAdminMode ? '/admin' : '/employee',
                        ),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: Text(
                          widget.isAdminMode
                              ? 'Back to Admin Queue'
                              : 'Back to My Grievances',
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    AlertBanner(message: _error!),
                  ],
                  const SizedBox(height: 8),
                  _buildMainTicketCard(g),
                  if (widget.isAdminMode) ...[
                    const SizedBox(height: 14),
                    _buildAdminControlsCard(),
                  ],
                  const SizedBox(height: 14),
                  _buildAttachmentsCard(g),
                  const SizedBox(height: 14),
                  _buildRepliesCard(g),
                ],
              ),
            ),
    );
  }

  Widget _buildMainTicketCard(Grievance g) {
    final isSpeakingMain = _speakingKey == 'main';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                g.displayTicket,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              if (g.isAnonymous)
                const StatusPill(
                  label: 'Anonymous',
                  foreground: AppColors.textSecondary,
                  background: AppColors.bgSubtle,
                ),
              buildPriorityBadge(g.priority),
              buildGrievanceStatusBadge(g.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            g.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            g.description,
            style: const TextStyle(
              fontSize: 15.5,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _toggleSpeak('main', g.description, g.language),
            icon: Icon(
              isSpeakingMain ? Icons.stop_circle_outlined : Icons.volume_up,
              size: 18,
              color: isSpeakingMain ? AppColors.danger : AppColors.primary,
            ),
            label: Text(isSpeakingMain ? 'Stop Audio' : 'Listen'),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _MetaItem(label: 'Category', value: g.categoryName ?? '—'),
              _MetaItem(label: 'Department', value: g.departmentName ?? '—'),
              _MetaItem(
                label: 'Assigned To',
                value:
                    (g.assignedToName != null && g.assignedToName!.isNotEmpty)
                    ? g.assignedToName!
                    : 'Unassigned',
              ),
              _MetaItem(label: 'Language', value: g.language),
              _MetaItem(label: 'Submitted By', value: g.displaySubmitter),
              _MetaItem(
                label: 'Created At',
                value: formatDisplayDate(g.createdAt),
              ),
              _MetaItem(label: 'SLA Due', value: formatDisplayDate(g.slaDueAt)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdminControlsCard() {
    final isResolved = _grievance?.status == 'RESOLVED';
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.obsidian, AppColors.deepSlate],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadii.lg - 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.glacierCyan.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 18,
                    color: AppColors.glacierCyan,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Admin Controls',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (_grievance != null)
                  buildGrievanceStatusBadge(_grievance!.status),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bgPage,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.assignment_ind_outlined,
                            size: 17,
                            color: AppColors.obsidian,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Assign Ticket',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          if (_isTicketAssigned)
                            const StatusPill(
                              label: 'Assigned',
                              foreground: AppColors.obsidian,
                              background: AppColors.iceMist,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: ValueKey(
                          'assign_dept_${_assignDepartmentId}_${_adminDepartments.length}',
                        ),
                        initialValue: _assignDepartmentId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Department',
                          prefixIcon: Icon(Icons.business_outlined, size: 18),
                        ),
                        items: _adminDepartments
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(d.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _assignDepartmentId = v),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        key: ValueKey(
                          'assign_user_${_assignUserId}_${_adminUsers.length}',
                        ),
                        initialValue: _assignUserId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Assignee',
                          prefixIcon: Icon(Icons.person_outline, size: 18),
                        ),
                        items: _adminUsers
                            .map(
                              (u) => DropdownMenuItem(
                                value: u.id,
                                child: Text('${u.fullName} (${u.role})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _assignUserId = v),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _savingAdminAction ? null : _assignTicket,
                        icon: Icon(
                          _isTicketAssigned
                              ? Icons.edit_outlined
                              : Icons.person_add_alt_1_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _savingAdminAction
                              ? (_isTicketAssigned
                                    ? 'Updating...'
                                    : 'Assigning...')
                              : (_isTicketAssigned
                                    ? 'Edit Assignment'
                                    : 'Assign Ticket'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bgPage,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 17,
                            color: AppColors.obsidian,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'SLA & Resolution',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _savingAdminAction ? null : _pickSlaDateTime,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgSurface,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            border: Border.all(color: AppColors.borderColor),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.event_outlined,
                                size: 18,
                                color: AppColors.slateCharcoal,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'SLA Deadline',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _selectedSlaDueAt == null
                                          ? 'Tap to set SLA due date'
                                          : DateFormat(
                                              'dd MMM yyyy, HH:mm',
                                            ).format(_selectedSlaDueAt!),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.edit_calendar_outlined,
                                size: 18,
                                color: AppColors.steelGray,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  (_savingAdminAction ||
                                      _selectedSlaDueAt == null)
                                  ? null
                                  : () => _submitStatusOrSla(
                                      status: _grievance?.status ?? 'SUBMITTED',
                                      successMessage: 'SLA due date updated',
                                    ),
                              icon: const Icon(Icons.save_outlined, size: 16),
                              label: const Text('Save SLA'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: isResolved
                                ? Container(
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.successSoft,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      border: Border.all(
                                        color: AppColors.success.withValues(
                                          alpha: 0.3,
                                        ),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          size: 16,
                                          color: AppColors.success,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Resolved',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : ElevatedButton.icon(
                                    onPressed: _savingAdminAction
                                        ? null
                                        : () => _submitStatusOrSla(
                                            status: 'RESOLVED',
                                            successMessage:
                                                'Grievance marked as resolved',
                                          ),
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                    ),
                                    label: const Text('Mark Resolved'),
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
        ],
      ),
    );
  }

  Widget _buildAttachmentsCard(Grievance g) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Attachments (${g.attachments.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _uploadingFile ? null : _uploadAttachment,
                icon: const Icon(Icons.upload_file, size: 16),
                label: Text(_uploadingFile ? 'Uploading...' : '+ Upload File'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (g.attachments.isEmpty)
            const Text(
              'No attachments uploaded yet (max 10 MB per file).',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            )
          else
            ...g.attachments.map(
              (att) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.attach_file,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            att.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (att.formattedSizeMb.isNotEmpty)
                            Text(
                              att.formattedSizeMb,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _downloadAttachment(att),
                      icon: const Icon(Icons.download, size: 16),
                      label: const Text('Download'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRepliesCard(Grievance g) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.iceMist.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  size: 20,
                  color: AppColors.obsidian,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Group Discussion',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      g.replies.isEmpty
                          ? 'No messages yet'
                          : '${g.replies.length} message${g.replies.length == 1 ? '' : 's'} · Tap to open chat',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
          if (g.replies.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: g.replies.last.isInternalNote
                    ? AppColors.warningSoft
                    : AppColors.bgPage,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: g.replies.last.isInternalNote
                      ? AppColors.warning.withValues(alpha: 0.4)
                      : AppColors.borderColor,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (g.replies.last.isInternalNote) ...[
                        const Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'INTERNAL NOTE · ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                      Expanded(
                        child: Text(
                          (g.isAnonymous &&
                                  (g.replies.last.createdByRole == 'EMPLOYEE' ||
                                      g.replies.last.createdByName ==
                                          g.createdByName))
                              ? 'Complainant (Anonymous)'
                              : (g.replies.last.createdByName ?? 'Participant'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        formatDisplayDate(g.replies.last.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    g.replies.last.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => _openDiscussionSheet(g),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: Text(
              g.replies.isEmpty
                  ? 'Start Discussion'
                  : 'Open Discussion (${g.replies.length})',
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14.5,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
