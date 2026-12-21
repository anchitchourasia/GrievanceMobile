import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/otp_dark_theme.dart';

/// Six-digit dark-theme OTP input row with:
/// - Charcoal fill, 12px radius, no border when empty
/// - Yellow border & cursor when active
/// - Red border on error
/// - Digit pop/scale-in animation (0.6 -> 1.0, easeOutBack, ~180ms)
/// - Auto-advance, backspace moves back & clears previous
/// - Paste full 6-digit code distributes across boxes
/// - `AutofillHints.oneTimeCode` support
/// - Subtle horizontal shake animation triggered on error
class OtpInputRow extends StatefulWidget {
  const OtpInputRow({
    super.key,
    required this.controllers,
    required this.focusNodes,
    required this.isError,
    required this.enabled,
    required this.onChanged,
    required this.onCompleted,
    this.shakeToken = 0,
  });

  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final bool isError;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;
  final int shakeToken;

  @override
  State<OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<OtpInputRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  final List<int> _digitVersions = List.filled(6, 0);
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: OtpDarkDurations.errorShake,
    );
    for (var i = 0; i < widget.focusNodes.length; i++) {
      final idx = i;
      widget.focusNodes[i].addListener(() {
        if (widget.focusNodes[idx].hasFocus && mounted) {
          setState(() => _activeIndex = idx);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant OtpInputRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeToken != oldWidget.shakeToken && widget.shakeToken > 0) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  String get _currentCode => widget.controllers.map((c) => c.text).join();

  void _distributePaste(String digits, int startIndex) {
    final clean = digits.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;

    final start = clean.length >= 6 ? 0 : startIndex;
    for (var i = 0; i < clean.length && (start + i) < 6; i++) {
      final idx = start + i;
      widget.controllers[idx].text = clean[i];
      widget.controllers[idx].selection = const TextSelection.collapsed(
        offset: 1,
      );
      _digitVersions[idx]++;
    }

    final nextIdx = (start + clean.length).clamp(0, 5);
    widget.focusNodes[nextIdx].requestFocus();
    setState(() {});

    final code = _currentCode;
    widget.onChanged(code);
    if (code.length == 6) {
      widget.onCompleted(code);
    }
  }

  void _handleTextChanged(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 1) {
      _distributePaste(digits, index);
      return;
    }

    if (digits.isEmpty) {
      widget.controllers[index].clear();
      setState(() {});
      widget.onChanged(_currentCode);
      return;
    }

    widget.controllers[index].text = digits;
    widget.controllers[index].selection = const TextSelection.collapsed(
      offset: 1,
    );
    _digitVersions[index]++;
    setState(() {});

    final code = _currentCode;
    widget.onChanged(code);

    if (index < 5) {
      widget.focusNodes[index + 1].requestFocus();
    }
    if (code.length == 6) {
      widget.onCompleted(code);
    }
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        widget.controllers[index].text.isEmpty &&
        index > 0) {
      widget.controllers[index - 1].clear();
      widget.focusNodes[index - 1].requestFocus();
      setState(() {});
      widget.onChanged(_currentCode);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: AnimatedBuilder(
        animation: _shakeController,
        builder: (context, child) {
          final dx =
              math.sin(_shakeController.value * math.pi * 4) *
              (1 - _shakeController.value) *
              8.0;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (index) {
            final hasFocus =
                widget.focusNodes[index].hasFocus || _activeIndex == index;
            final text = widget.controllers[index].text;

            Color? borderColor;
            double borderWidth = 0;
            if (widget.isError) {
              borderColor = OtpDarkColors.error;
              borderWidth = 1.5;
            } else if (hasFocus && widget.enabled) {
              borderColor = OtpDarkColors.accentYellow;
              borderWidth = 1.5;
            }

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0 : 4,
                  right: index == 5 ? 0 : 4,
                ),
                child: Semantics(
                  label: 'OTP digit ${index + 1} of 6',
                  child: Focus(
                    onKeyEvent: (_, event) => _handleKeyEvent(index, event),
                    child: Container(
                      height: OtpDarkSpacing.otpBoxHeight,
                      constraints: const BoxConstraints(
                        maxWidth: OtpDarkSpacing.otpBoxWidth,
                      ),
                      decoration: BoxDecoration(
                        color: OtpDarkColors.surface,
                        borderRadius: BorderRadius.circular(
                          OtpDarkSpacing.otpBoxRadius,
                        ),
                        border: borderColor == null
                            ? null
                            : Border.all(
                                color: borderColor,
                                width: borderWidth,
                              ),
                      ),
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (text.isNotEmpty)
                            TweenAnimationBuilder<double>(
                              key: ValueKey(
                                'digit_${index}_${_digitVersions[index]}',
                              ),
                              tween: Tween<double>(begin: 0.6, end: 1.0),
                              duration: OtpDarkDurations.digitPopIn,
                              curve: Curves.easeOutBack,
                              builder: (context, scale, child) =>
                                  Transform.scale(scale: scale, child: child),
                              child: Text(
                                text,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: OtpDarkColors.textPrimary,
                                ),
                              ),
                            ),
                          TextField(
                            controller: widget.controllers[index],
                            focusNode: widget.focusNodes[index],
                            enabled: widget.enabled,
                            keyboardType: TextInputType.number,
                            textInputAction: index == 5
                                ? TextInputAction.done
                                : TextInputAction.next,
                            autofillHints: index == 0
                                ? const [AutofillHints.oneTimeCode]
                                : null,
                            textAlign: TextAlign.center,
                            showCursor: text.isEmpty,
                            cursorColor: OtpDarkColors.accentYellow,
                            cursorWidth: 1.8,
                            cursorHeight: 22,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.transparent,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                              counterText: '',
                            ),
                            onChanged: (value) =>
                                _handleTextChanged(index, value),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
