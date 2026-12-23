import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/auth_models.dart';
import '../models/grievance_models.dart';
import '../providers/app_providers.dart';

class GrievanceChatSheet extends ConsumerStatefulWidget {
  const GrievanceChatSheet({
    super.key,
    required this.initialGrievance,
    required this.isAdminMode,
    this.onGrievanceUpdated,
  });

  final Grievance initialGrievance;
  final bool isAdminMode;
  final VoidCallback? onGrievanceUpdated;

  @override
  ConsumerState<GrievanceChatSheet> createState() => _GrievanceChatSheetState();
}

class _GrievanceChatSheetState extends ConsumerState<GrievanceChatSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FlutterTts _tts = FlutterTts();

  late Grievance _grievance;
  bool _isInternalNote = false;
  bool _isSending = false;
  bool _isRefreshing = false;
  int? _speakingReplyId;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _grievance = widget.initialGrievance;
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingReplyId = null);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speakingReplyId = null);
    });
    _scrollToBottom(jump: true);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _refreshSilently(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _tts.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (!_scrollController.position.hasContentDimensions) return;
      final target = _scrollController.position.maxScrollExtent;
      if (jump) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _refreshSilently() async {
    if (!mounted || _isSending || _isRefreshing) return;
    try {
      final latest = await ref
          .read(grievanceServiceProvider)
          .getGrievanceById(_grievance.id);
      if (!mounted) return;
      if (latest.replies.length != _grievance.replies.length ||
          latest.status != _grievance.status) {
        setState(() => _grievance = latest);
        widget.onGrievanceUpdated?.call();
        _scrollToBottom();
      }
    } catch (_) {
      // Silent background sync; ignore transient errors.
    }
  }

  Future<void> _manualRefresh() async {
    if (_isRefreshing) return;
    setState(() {
      _isRefreshing = true;
      _error = null;
    });
    try {
      final latest = await ref
          .read(grievanceServiceProvider)
          .getGrievanceById(_grievance.id);
      if (!mounted) return;
      setState(() => _grievance = latest);
      widget.onGrievanceUpdated?.call();
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
      _error = null;
    });

    try {
      final service = ref.read(grievanceServiceProvider);
      await service.addReply(
        grievanceId: _grievance.id,
        message: text,
        isInternalNote: widget.isAdminMode ? _isInternalNote : false,
      );
      _controller.clear();
      final updated = await service.getGrievanceById(_grievance.id);
      if (!mounted) return;
      setState(() {
        _grievance = updated;
        _isInternalNote = false;
      });
      widget.onGrievanceUpdated?.call();
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleSpeak(GrievanceReply reply) async {
    if (_speakingReplyId == reply.id) {
      await _tts.stop();
      if (mounted) setState(() => _speakingReplyId = null);
      return;
    }
    await _tts.stop();
    final lang = _grievance.language.isNotEmpty ? _grievance.language : 'en-IN';
    await _tts.setLanguage(lang);
    if (mounted) setState(() => _speakingReplyId = reply.id);
    await _tts.speak(reply.message);
  }

  bool _isReplyFromMe(GrievanceReply reply, AuthUser? currentUser) {
    if (currentUser == null) return false;
    if (reply.createdByUserId != null) {
      return reply.createdByUserId == currentUser.id;
    }
    if (reply.createdByName != null &&
        reply.createdByName!.trim().toLowerCase() ==
            currentUser.fullName.trim().toLowerCase()) {
      return true;
    }
    return false;
  }

  bool _isReplyFromComplainant(GrievanceReply reply) {
    if (reply.createdByRole != null) {
      return reply.createdByRole!.toUpperCase() == 'EMPLOYEE';
    }
    if (_grievance.createdByUserId != null && reply.createdByUserId != null) {
      return reply.createdByUserId == _grievance.createdByUserId;
    }
    final replyName = (reply.createdByName ?? '').trim().toLowerCase();
    if (replyName == 'anonymous' || replyName == 'complainant') return true;
    final submitter = (_grievance.createdByName ?? '').trim().toLowerCase();
    if (submitter.isNotEmpty && replyName == submitter) return true;
    return false;
  }

  String _dateKey(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authStateProvider).user;
    final canSend = !_isSending && _controller.text.trim().isNotEmpty;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.88,
        decoration: const BoxDecoration(
          color: AppColors.bgPage,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: Column(
            children: [
              _buildHeader(),
              if (_error != null)
                Container(
                  width: double.infinity,
                  color: AppColors.dangerSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Expanded(child: _buildMessages(currentUser)),
              _buildInputBar(canSend),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final replyCount = _grievance.replies.length;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.obsidian, AppColors.deepSlate],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.iceMist.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.glacierCyan.withValues(alpha: 0.18),
                  border: Border.all(
                    color: AppColors.glacierCyan.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  color: AppColors.glacierCyan,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_grievance.displayTicket} · Group Discussion',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_grievance.isAnonymous ? 'Complainant (Anonymous)' : _grievance.displaySubmitter} · Authorities · $replyCount msg${replyCount == 1 ? '' : 's'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.iceMist,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh Messages',
                onPressed: _isRefreshing ? null : _manualRefresh,
                icon: _isRefreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.glacierCyan,
                        ),
                      )
                    : const Icon(Icons.refresh, color: AppColors.iceMist),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.iceMist),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMessages(AuthUser? currentUser) {
    final replies = _grievance.replies;
    if (replies.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.iceMist.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 36,
                  color: AppColors.obsidian,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'No messages yet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Start the discussion below. Authorized admins and the complainant can communicate here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      itemCount: replies.length,
      itemBuilder: (context, index) {
        final reply = replies[index];
        final currentKey = _dateKey(reply.createdAt);
        final prevKey = index > 0 ? _dateKey(replies[index - 1].createdAt) : '';
        final showDateChip =
            currentKey.isNotEmpty && (index == 0 || currentKey != prevKey);

        final isMe = _isReplyFromMe(reply, currentUser);
        final isComplainant = _isReplyFromComplainant(reply);

        return Column(
          children: [
            if (showDateChip) _DateChip(label: currentKey),
            _GroupChatBubble(
              reply: reply,
              isMe: isMe,
              isComplainant: isComplainant,
              isAnonymousTicket: _grievance.isAnonymous,
              fallbackDept: _grievance.departmentName,
              isSpeaking: _speakingReplyId == reply.id,
              onToggleSpeak: () => _toggleSpeak(reply),
            ),
          ],
        );
      },
    );
  }

  bool get _isClosed {
    final s = _grievance.status.toUpperCase();
    return s == 'RESOLVED' || s == 'CLOSED';
  }

  Widget _buildInputBar(bool canSend) {
    if (_isClosed) {
      return Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.stageResolvedSoft,
          border: Border(top: BorderSide(color: AppColors.borderColor)),
        ),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: MediaQuery.of(context).padding.bottom + 14,
        ),
        child: const Row(
          children: [
            Icon(
              Icons.verified_rounded,
              color: AppColors.stageResolved,
              size: 20,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'This grievance is resolved and closed. Please raise a new grievance if you need further assistance.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        border: const Border(top: BorderSide(color: AppColors.borderColor)),
        boxShadow: [
          BoxShadow(
            color: AppColors.obsidian.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 14,
        right: 14,
        top: 10,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isAdminMode) ...[
            Row(
              children: [
                Expanded(
                  child: _ModePill(
                    label: 'Public Reply',
                    icon: Icons.public_outlined,
                    selected: !_isInternalNote,
                    activeColor: AppColors.glacierCyan,
                    activeText: AppColors.obsidian,
                    onTap: () => setState(() => _isInternalNote = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModePill(
                    label: 'Internal Note',
                    icon: Icons.lock_outline,
                    selected: _isInternalNote,
                    activeColor: AppColors.warningSoft,
                    activeBorder: AppColors.warning,
                    activeText: AppColors.warning,
                    onTap: () => setState(() => _isInternalNote = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: _isInternalNote
                        ? AppColors.warningSoft.withValues(alpha: 0.6)
                        : AppColors.bgPage,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _isInternalNote
                          ? AppColors.warning
                          : AppColors.borderColor,
                      width: _isInternalNote ? 1.5 : 1.0,
                    ),
                  ),
                  child: TextField(
                    controller: _controller,
                    enabled: !_isSending,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: _isInternalNote
                          ? 'Write private internal note...'
                          : 'Type your message...',
                      hintStyle: TextStyle(
                        color: _isInternalNote
                            ? AppColors.warning
                            : AppColors.textMuted,
                        fontSize: 15,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) {
                      if (canSend) _send();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: canSend ? _send : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: canSend
                        ? (_isInternalNote
                              ? AppColors.warning
                              : AppColors.glacierCyan)
                        : AppColors.iceMist,
                    shape: BoxShape.circle,
                  ),
                  child: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.obsidian,
                          ),
                        )
                      : Icon(
                          Icons.arrow_upward_rounded,
                          color: canSend
                              ? (_isInternalNote
                                    ? Colors.white
                                    : AppColors.obsidian)
                              : AppColors.steelGray,
                          size: 21,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeText,
    required this.onTap,
    this.activeBorder,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color activeText;
  final Color? activeBorder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColors.bgPage,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected
                ? (activeBorder ?? activeColor)
                : AppColors.borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? activeText : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? activeText : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupChatBubble extends StatelessWidget {
  const _GroupChatBubble({
    required this.reply,
    required this.isMe,
    required this.isComplainant,
    required this.isAnonymousTicket,
    required this.fallbackDept,
    required this.isSpeaking,
    required this.onToggleSpeak,
  });

  final GrievanceReply reply;
  final bool isMe;
  final bool isComplainant;
  final bool isAnonymousTicket;
  final String? fallbackDept;
  final bool isSpeaking;
  final VoidCallback onToggleSpeak;

  String _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return '';
    return DateFormat('hh:mm a').format(dt);
  }

  String _senderDisplayName() {
    if (isComplainant && isAnonymousTicket) {
      return 'Complainant (Anonymous)';
    }
    final name = (reply.createdByName ?? '').trim();
    if (name.isNotEmpty) return name;
    return isComplainant ? 'Complainant' : 'Authority';
  }

  String _senderBadgeText() {
    if (isComplainant) return 'Complainant';
    final roleRaw = (reply.createdByRole ?? '').toUpperCase();
    final roleLabel = roleRaw == 'SUPER_ADMIN'
        ? 'Super Admin'
        : (roleRaw == 'ADMIN' ? 'Admin' : 'Authority');
    final dept = (reply.createdByDepartment ?? fallbackDept ?? '').trim();
    if (dept.isNotEmpty) return '$roleLabel · $dept';
    return roleLabel;
  }

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: reply.message));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInternal = reply.isInternalNote;
    final senderName = _senderDisplayName();
    final badgeText = _senderBadgeText();
    final initial = senderName.isNotEmpty ? senderName[0].toUpperCase() : 'U';
    final formattedTime = _formatTime(reply.createdAt);

    final Color bubbleBg;
    final Color textColor;
    final Color timeColor;
    final Border? bubbleBorder;
    final LinearGradient? bubbleGradient;

    if (isInternal) {
      bubbleBg = AppColors.warningSoft;
      textColor = AppColors.obsidian;
      timeColor = AppColors.warning;
      bubbleBorder = Border.all(
        color: AppColors.warning.withValues(alpha: 0.55),
        width: 1.4,
      );
      bubbleGradient = null;
    } else if (isMe) {
      bubbleBg = AppColors.obsidian;
      textColor = Colors.white;
      timeColor = AppColors.iceMist;
      bubbleBorder = null;
      bubbleGradient = const LinearGradient(
        colors: [AppColors.obsidian, AppColors.deepSlate],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else if (isComplainant) {
      bubbleBg = AppColors.iceMist.withValues(alpha: 0.55);
      textColor = AppColors.obsidian;
      timeColor = AppColors.slateCharcoal;
      bubbleBorder = Border.all(
        color: AppColors.glacierCyan.withValues(alpha: 0.7),
        width: 1.3,
      );
      bubbleGradient = null;
    } else {
      bubbleBg = AppColors.bgSurface;
      textColor = AppColors.obsidian;
      timeColor = AppColors.textMuted;
      bubbleBorder = Border.all(color: AppColors.borderColor, width: 1.2);
      bubbleGradient = null;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: isComplainant
                  ? AppColors.glacierCyan
                  : AppColors.obsidian,
              child: Text(
                initial,
                style: TextStyle(
                  color: isComplainant ? AppColors.obsidian : AppColors.iceMist,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () => _copy(context),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                  minWidth: 110,
                ),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                decoration: BoxDecoration(
                  color: bubbleGradient == null ? bubbleBg : null,
                  gradient: bubbleGradient,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isMe ? 18 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 18),
                  ),
                  border: bubbleBorder,
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isInternal) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        margin: const EdgeInsets.only(bottom: 7),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline,
                              size: 13,
                              color: AppColors.warning,
                            ),
                            SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'INTERNAL NOTE · HIDDEN FROM COMPLAINANT',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.warning,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (!isMe || isInternal)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              senderName,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: isInternal
                                    ? AppColors.obsidian
                                    : (isComplainant
                                          ? AppColors.obsidian
                                          : AppColors.deepSlate),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isComplainant
                                    ? AppColors.glacierCyan
                                    : AppColors.iceMist,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              child: Text(
                                badgeText,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.obsidian,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      reply.message,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15.5,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        InkWell(
                          onTap: onToggleSpeak,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              isSpeaking
                                  ? Icons.stop_circle_outlined
                                  : Icons.volume_up_outlined,
                              size: 16,
                              color: isSpeaking ? AppColors.danger : timeColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (formattedTime.isNotEmpty)
                          Text(
                            formattedTime,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: timeColor,
                            ),
                          ),
                        if (isMe && !isInternal) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.done_all_rounded,
                            size: 14,
                            color: AppColors.glacierCyan,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
