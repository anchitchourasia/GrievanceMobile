import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/otp_dark_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/country_code.dart';
import '../providers/app_providers.dart';
import '../widgets/bouncing_dots_overlay.dart';
import '../widgets/gms_brand_mark.dart';
import '../widgets/language_toggle_pill.dart';
import 'otp_verification_screen.dart';

/// System-palette Phone Number entry screen synced with [IntroScreen] and
/// the main GMS app components (`StadiumBorder` pill buttons, `AppColors`).
///
/// The phone input block rests in the vertical center and smoothly slides
/// upward when the soft keyboard opens.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();

  CountryCode _selectedCountry = CountryCode.india;
  OtpFlowState _flowState = OtpFlowState.idle;
  String? _errorMessage;
  bool _showTestAccounts = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  String get _cleanDigits =>
      _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _isValidPhone => _cleanDigits.length >= 8;

  String get _formattedFullNumber =>
      '${_selectedCountry.dialCode} $_cleanDigits';

  void _resetToBlank() {
    if (!mounted) return;
    _phoneController.clear();
    setState(() {
      _selectedCountry = CountryCode.india;
      _flowState = OtpFlowState.idle;
      _errorMessage = null;
    });
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _continue() async {
    if (!_isValidPhone || _flowState == OtpFlowState.sending) return;
    FocusScope.of(context).unfocus();

    final displayPhone = _formattedFullNumber;
    final authIdentifier = displayPhone;

    setState(() {
      _flowState = OtpFlowState.sending;
      _errorMessage = null;
    });

    final delegate = ref.read(otpAuthDelegateProvider);
    final error = await delegate.sendCode(phoneNumber: authIdentifier);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _flowState = OtpFlowState.error;
        _errorMessage = error;
      });
      return;
    }

    setState(() => _flowState = OtpFlowState.idle);

    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: OtpDarkDurations.pageTransition,
        pageBuilder: (context, animation, secondaryAnimation) =>
            OtpVerificationScreen(
              displayPhoneNumber: displayPhone,
              authIdentifier: authIdentifier,
              onStartOver: _resetToBlank,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCountryPicker() async {
    final chosen = await showModalBottomSheet<CountryCode>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.deepSlate,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.md)),
      ),
      builder: (context) => _CountryPickerSheet(selected: _selectedCountry),
    );

    if (chosen != null && mounted) {
      setState(() => _selectedCountry = chosen);
    }
  }

  void _selectTestAccount(String mobile) {
    setState(() {
      _selectedCountry = CountryCode.india;
      _phoneController.text = mobile;
      _errorMessage = null;
    });
    _phoneController.selection = TextSelection.collapsed(offset: mobile.length);
  }

  void _showHelp() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Enter your registered mobile number to receive a 6-digit OTP.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSending = _flowState == OtpFlowState.sending;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isKeyboardOpen = viewInsetsBottom > 0;

    return Theme(
      data: OtpDarkTheme.themeData,
      child: PopScope(
        canPop: !isSending,
        child: Scaffold(
          backgroundColor: AppColors.obsidian,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              // Base gradient + soft ambient glacierCyan glow echoing Intro silk
              Container(
                decoration: OtpDarkTheme.backgroundGradient,
                child: Stack(
                  children: [
                    Positioned(
                      top: -120,
                      right: -90,
                      child: IgnorePointer(
                        child: Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.glacierCyan.withValues(alpha: 0.16),
                                AppColors.glacierCyan.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -140,
                      left: -100,
                      child: IgnorePointer(
                        child: Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.slateCharcoal.withValues(alpha: 0.35),
                                AppColors.obsidian.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      child: AnimatedPadding(
                        duration: OtpDarkDurations.keyboardSlide,
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.only(bottom: viewInsetsBottom),
                        child: Column(
                          children: [
                            // Top bar: Hero brand mark + Help?
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: OtpDarkSpacing.horizontalPadding,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Hero(
                                    tag: 'gms_brand_mark',
                                    child: Material(
                                      color: Colors.transparent,
                                      child: GmsBrandMark(label: 'HEG · GMS'),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const LanguageTogglePill(
                                        darkSurface: true,
                                      ),
                                      const SizedBox(width: 6),
                                      TextButton(
                                        onPressed: isSending ? null : _showHelp,
                                        child: const Text(
                                          'Help?',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.silverGray,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Centered phone input block that smoothly slides up
                            Expanded(
                              child: AnimatedAlign(
                                duration: OtpDarkDurations.keyboardSlide,
                                curve: Curves.easeOutCubic,
                                alignment: isKeyboardOpen
                                    ? const Alignment(0, -0.35)
                                    : const Alignment(0, -0.06),
                                child: SingleChildScrollView(
                                  physics: const ClampingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal:
                                        OtpDarkSpacing.horizontalPadding,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppLocalizations.of(context).phoneTitle,
                                        style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.iceMist,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        AppLocalizations.of(
                                          context,
                                        ).phoneSubtitle,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: AppColors.silverGray,
                                          height: 1.45,
                                        ),
                                      ),
                                      const SizedBox(height: 26),
                                      Row(
                                        children: [
                                          // Country selector pill
                                          Semantics(
                                            button: true,
                                            label:
                                                'Selected country ${_selectedCountry.name} ${_selectedCountry.dialCode}',
                                            child: Material(
                                              color: AppColors.deepSlate,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    OtpDarkSpacing.fieldRadius,
                                                  ),
                                              child: InkWell(
                                                onTap: isSending
                                                    ? null
                                                    : _openCountryPicker,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      OtpDarkSpacing
                                                          .fieldRadius,
                                                    ),
                                                child: Container(
                                                  height: 54,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          OtpDarkSpacing
                                                              .fieldRadius,
                                                        ),
                                                    border: Border.all(
                                                      color: AppColors
                                                          .slateCharcoal,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        _selectedCountry.flag,
                                                        style: const TextStyle(
                                                          fontSize: 20,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        _selectedCountry
                                                            .dialCode,
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              AppColors.iceMist,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 2),
                                                      const Icon(
                                                        Icons
                                                            .keyboard_arrow_down_rounded,
                                                        size: 18,
                                                        color: AppColors
                                                            .silverGray,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          // Phone number field
                                          Expanded(
                                            child: TextField(
                                              controller: _phoneController,
                                              focusNode: _phoneFocusNode,
                                              enabled: !isSending,
                                              keyboardType: TextInputType.phone,
                                              textInputAction:
                                                  TextInputAction.done,
                                              autofillHints: const [
                                                AutofillHints
                                                    .telephoneNumberNational,
                                              ],
                                              cursorColor:
                                                  AppColors.glacierCyan,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                                color: AppColors.iceMist,
                                              ),
                                              inputFormatters: [
                                                FilteringTextInputFormatter.allow(
                                                  RegExp(r'[\d\s]'),
                                                ),
                                                LengthLimitingTextInputFormatter(
                                                  18,
                                                ),
                                              ],
                                              onChanged: (_) {
                                                if (_errorMessage != null) {
                                                  setState(() {
                                                    _errorMessage = null;
                                                    _flowState =
                                                        OtpFlowState.idle;
                                                  });
                                                } else {
                                                  setState(() {});
                                                }
                                              },
                                              onSubmitted: (_) => _continue(),
                                              decoration: InputDecoration(
                                                hintText: AppLocalizations.of(
                                                  context,
                                                ).phoneHint,
                                                hintStyle: const TextStyle(
                                                  color: AppColors.steelGray,
                                                  fontSize: 15,
                                                ),
                                                filled: true,
                                                fillColor: AppColors.deepSlate,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 16,
                                                    ),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        OtpDarkSpacing
                                                            .fieldRadius,
                                                      ),
                                                  borderSide: const BorderSide(
                                                    color:
                                                        AppColors.slateCharcoal,
                                                  ),
                                                ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            OtpDarkSpacing
                                                                .fieldRadius,
                                                          ),
                                                      borderSide:
                                                          const BorderSide(
                                                            color: AppColors
                                                                .slateCharcoal,
                                                          ),
                                                    ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            OtpDarkSpacing
                                                                .fieldRadius,
                                                          ),
                                                      borderSide:
                                                          const BorderSide(
                                                            color: AppColors
                                                                .glacierCyan,
                                                            width: 1.6,
                                                          ),
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_errorMessage != null) ...[
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.info_outline_rounded,
                                              size: 16,
                                              color: AppColors.danger,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                _errorMessage!,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.danger,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Bottom docked QA chips + Continue StadiumBorder pill CTA
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                OtpDarkSpacing.horizontalPadding,
                                0,
                                OtpDarkSpacing.horizontalPadding,
                                20,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!isKeyboardOpen) ...[
                                    TextButton.icon(
                                      onPressed: isSending
                                          ? null
                                          : () => setState(
                                              () => _showTestAccounts =
                                                  !_showTestAccounts,
                                            ),
                                      icon: Icon(
                                        _showTestAccounts
                                            ? Icons.expand_less_rounded
                                            : Icons.expand_more_rounded,
                                        size: 16,
                                        color: AppColors.silverGray,
                                      ),
                                      label: Text(
                                        AppLocalizations.of(
                                          context,
                                        ).testAccountsLabel,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.silverGray,
                                        ),
                                      ),
                                    ),
                                    if (_showTestAccounts) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.center,
                                        children: [
                                          _TestAccountChip(
                                            label: 'Employee · 9876543210',
                                            onTap: () => _selectTestAccount(
                                              '9876543210',
                                            ),
                                          ),
                                          _TestAccountChip(
                                            label: 'HR Admin · 9876543211',
                                            onTap: () => _selectTestAccount(
                                              '9876543211',
                                            ),
                                          ),
                                          _TestAccountChip(
                                            label: 'Super Admin · 9999999999',
                                            onTap: () => _selectTestAccount(
                                              '9999999999',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                  ],
                                  SizedBox(
                                    width: double.infinity,
                                    height: OtpDarkSpacing.buttonHeight,
                                    child: ElevatedButton(
                                      onPressed: _isValidPhone && !isSending
                                          ? _continue
                                          : null,
                                      style: ButtonStyle(
                                        backgroundColor:
                                            WidgetStateProperty.resolveWith((
                                              states,
                                            ) {
                                              if (states.contains(
                                                WidgetState.disabled,
                                              )) {
                                                return AppColors.deepSlate;
                                              }
                                              if (states.contains(
                                                WidgetState.pressed,
                                              )) {
                                                return AppColors.iceMist;
                                              }
                                              return AppColors.glacierCyan;
                                            }),
                                        foregroundColor:
                                            WidgetStateProperty.resolveWith((
                                              states,
                                            ) {
                                              if (states.contains(
                                                WidgetState.disabled,
                                              )) {
                                                return AppColors.steelGray;
                                              }
                                              return AppColors.obsidian;
                                            }),
                                        elevation: WidgetStateProperty.all(0),
                                        shape: WidgetStateProperty.all(
                                          const StadiumBorder(),
                                        ),
                                      ),
                                      child: Text(
                                        AppLocalizations.of(
                                          context,
                                        ).continueLabel,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSending)
                const BouncingDotsOverlay(label: 'Sending code...'),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountryPickerSheet extends StatefulWidget {
  const _CountryPickerSheet({required this.selected});

  final CountryCode selected;

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = CountryCode.supported.where((c) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.dialCode.contains(q) ||
          c.isoCode.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.slateCharcoal,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Select country',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.iceMist,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              cursorColor: AppColors.glacierCyan,
              style: const TextStyle(color: AppColors.iceMist),
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search country or code',
                hintStyle: const TextStyle(color: AppColors.steelGray),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.silverGray,
                ),
                filled: true,
                fillColor: AppColors.obsidian,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  borderSide: const BorderSide(color: AppColors.slateCharcoal),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  borderSide: const BorderSide(color: AppColors.slateCharcoal),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  borderSide: const BorderSide(
                    color: AppColors.glacierCyan,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: AppColors.slateCharcoal),
                itemBuilder: (context, index) {
                  final country = filtered[index];
                  final isSelected = country.isoCode == widget.selected.isoCode;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Text(
                      country.flag,
                      style: const TextStyle(fontSize: 22),
                    ),
                    title: Text(
                      country.name,
                      style: const TextStyle(
                        color: AppColors.iceMist,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          country.dialCode,
                          style: const TextStyle(
                            color: AppColors.silverGray,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.glacierCyan,
                          ),
                        ],
                      ],
                    ),
                    onTap: () => Navigator.of(context).pop(country),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TestAccountChip extends StatelessWidget {
  const _TestAccountChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.deepSlate,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: AppColors.slateCharcoal),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.glacierCyan,
          ),
        ),
      ),
    );
  }
}
