import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../models/auth_models.dart';
import '../providers/app_providers.dart';
import '../widgets/status_badges.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());

  bool _isStepTwo = false;
  bool _isLoading = false;
  bool _showTestAccounts = false;

  String? _errorMessage;
  bool _isWarningError = false;
  OtpRequestResponse? _otpResponse;

  Timer? _expiryTimer;
  Timer? _resendTimer;
  int _expirySecondsLeft = 0;
  int _resendCooldownSeconds = 0;

  static final RegExp _emailRegex =
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _mobileRegex = RegExp(r'^\+?\d{10,15}$');

  @override
  void dispose() {
    _identifierController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _expiryTimer?.cancel();
    _resendTimer?.cancel();
    super.dispose();
  }

  bool _isValidIdentifier(String input) {
    final trimmed = input.trim();
    return _emailRegex.hasMatch(trimmed) || _mobileRegex.hasMatch(trimmed);
  }

  String get _otpValue => _otpControllers.map((c) => c.text).join();

  void _startTimers(int expiresInMinutes) {
    _expiryTimer?.cancel();
    _resendTimer?.cancel();
    setState(() {
      _expirySecondsLeft = expiresInMinutes * 60;
      _resendCooldownSeconds = 30;
    });

    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_expirySecondsLeft <= 1) {
        timer.cancel();
        setState(() => _expirySecondsLeft = 0);
      } else {
        setState(() => _expirySecondsLeft--);
      }
    });

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _resendCooldownSeconds = 0);
      } else {
        setState(() => _resendCooldownSeconds--);
      }
    });
  }

  String _formatCountdown(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _sendOtp({bool isResend = false}) async {
    final identifier = _identifierController.text.trim();
    if (!_isValidIdentifier(identifier)) {
      setState(() {
        _errorMessage =
            'Enter a valid 10-15 digit mobile number or email address.';
        _isWarningError = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isWarningError = false;
    });

    try {
      final res = await ref.read(authServiceProvider).requestOtp(identifier);
      if (!mounted) return;
      if (isResend) {
        for (final c in _otpControllers) {
          c.clear();
        }
      }
      setState(() {
        _otpResponse = res;
        _isStepTwo = true;
      });
      _startTimers(res.expiresInMinutes);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocusNodes.first.requestFocus();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isWarningError = e.isRateLimited;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpValue;
    if (otp.length != 6 || _expirySecondsLeft <= 0) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isWarningError = false;
    });

    try {
      final res = await ref.read(authServiceProvider).verifyOtp(
            identifier: _identifierController.text.trim(),
            otp: otp,
          );
      await ref.read(authStateProvider.notifier).setAuthenticatedSession(res);
      if (!mounted) return;
      context.go(res.user.role.homeRoute);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isWarningError = e.isRateLimited;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleOtpDigitChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      // Handle paste across all 6 boxes
      for (var i = 0; i < 6; i++) {
        _otpControllers[i].text = i < digits.length ? digits[i] : '';
      }
      final nextIndex = digits.length >= 6 ? 5 : digits.length;
      _otpFocusNodes[nextIndex].requestFocus();
      setState(() {});
      return;
    }

    _otpControllers[index].text = digits;
    if (digits.isNotEmpty && index < 5) {
      _otpFocusNodes[index + 1].requestFocus();
    } else if (digits.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  void _resetToStepOne() {
    _expiryTimer?.cancel();
    _resendTimer?.cancel();
    for (final c in _otpControllers) {
      c.clear();
    }
    setState(() {
      _isStepTwo = false;
      _otpResponse = null;
      _errorMessage = null;
      _isWarningError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.obsidian,
              AppColors.deepSlate,
              AppColors.iceMist,
            ],
            stops: [0.0, 0.48, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: AppColors.bgSurface,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(
                      color: AppColors.iceMist.withValues(alpha: 0.8),
                    ),
                    boxShadow: AppShadows.elevated,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.obsidian,
                                  AppColors.deepSlate,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.shield_outlined,
                                    color: AppColors.glacierCyan, size: 14),
                                SizedBox(width: 5),
                                Text(
                                  'GMS',
                                  style: TextStyle(
                                    color: AppColors.iceMist,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.iceMist.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.lock_outline,
                                    size: 12, color: AppColors.obsidian),
                                SizedBox(width: 4),
                                Text(
                                  'Secure OTP',
                                  style: TextStyle(
                                    color: AppColors.obsidian,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Grievance & Resolution Portal',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Confidential workplace support & transparent tracking',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_errorMessage != null) ...[
                        AlertBanner(
                          message: _errorMessage!,
                          isWarning: _isWarningError,
                        ),
                        const SizedBox(height: 16),
                      ],
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: KeyedSubtree(
                          key: ValueKey(_isStepTwo),
                          child:
                              !_isStepTwo ? _buildStepOne() : _buildStepTwo(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Mobile Number or Email',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _identifierController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _isLoading ? null : _sendOtp(),
          decoration: const InputDecoration(
            hintText: 'e.g. 9876543210 or name@company.com',
            prefixIcon: Icon(Icons.person_outline, size: 18),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            onPressed: _isLoading ? null : () => _sendOtp(),
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Send One-Time Password'),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: AppColors.bgSubtle,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.borderColor),
          ),
          child: Column(
            children: [
              InkWell(
                onTap: () =>
                    setState(() => _showTestAccounts = !_showTestAccounts),
                borderRadius: BorderRadius.circular(AppRadii.md),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.science_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Pre-seeded Test Accounts (Dev / QA)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Icon(
                        _showTestAccounts
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showTestAccounts) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TestAccountChip(
                        role: 'Employee',
                        mobile: '9876543210',
                        email: 'rahul.employee@democorp.in',
                        onTap: () => setState(
                          () => _identifierController.text = '9876543210',
                        ),
                      ),
                      _TestAccountChip(
                        role: 'HR Admin',
                        mobile: '9876543211',
                        email: 'hr.admin@democorp.in',
                        onTap: () => setState(
                          () => _identifierController.text = '9876543211',
                        ),
                      ),
                      _TestAccountChip(
                        role: 'Super Admin',
                        mobile: '9999999999',
                        email: 'superadmin@grievance.in',
                        onTap: () => setState(
                          () => _identifierController.text = '9999999999',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    final res = _otpResponse;
    final isExpired = _expirySecondsLeft <= 0;
    final canVerify = _otpValue.length == 6 && !isExpired && !_isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (res != null)
          AlertBanner(
            isInfo: true,
            message:
                '${res.message}\nCode sent via ${res.channel} to ${_identifierController.text.trim()}',
            trailing: StatusPill(
              label: isExpired
                  ? 'Expired'
                  : 'Expires in ${_formatCountdown(_expirySecondsLeft)}',
              foreground: isExpired ? AppColors.danger : AppColors.primary,
              background: isExpired ? AppColors.dangerSoft : Colors.white,
            ),
          ),
        const SizedBox(height: 18),
        const Text(
          'Enter 6-Digit Verification Code',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (index) {
            return SizedBox(
              width: 46,
              height: 52,
              child: KeyboardListener(
                focusNode: FocusNode(),
                onKeyEvent: (event) {
                  if (event is KeyDownEvent &&
                      event.logicalKey == LogicalKeyboardKey.backspace &&
                      _otpControllers[index].text.isEmpty &&
                      index > 0) {
                    _otpFocusNodes[index - 1].requestFocus();
                  }
                },
                child: TextField(
                  controller: _otpControllers[index],
                  focusNode: _otpFocusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (val) => _handleOtpDigitChanged(index, val),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        const Text(
          '3 failed attempts will lock the account for 15 minutes. Max 3 resends per hour.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            onPressed: canVerify ? _verifyOtp : null,
            child: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Verify & Sign In'),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              ),
              onPressed: _isLoading ? null : _resetToStepOne,
              child: const Text('← Change Mobile / Email'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              ),
              onPressed: (_resendCooldownSeconds > 0 || _isLoading)
                  ? null
                  : () => _sendOtp(isResend: true),
              child: Text(
                _resendCooldownSeconds > 0
                    ? 'Resend OTP in ${_resendCooldownSeconds}s'
                    : 'Resend OTP',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TestAccountChip extends StatelessWidget {
  const _TestAccountChip({
    required this.role,
    required this.mobile,
    required this.email,
    required this.onTap,
  });

  final String role;
  final String mobile;
  final String email;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: AppColors.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$role · $mobile',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              email,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
