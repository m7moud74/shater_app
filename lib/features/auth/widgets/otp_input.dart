import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Six (configurable) single-digit boxes with auto-advance.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    this.length = 6,
    this.initialValue,
    required this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
  });

  final int length;
  final String? initialValue;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final bool enabled;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    final initialDigits = (widget.initialValue ?? '').replaceAll(
      RegExp(r'\D'),
      '',
    );
    for (var i = 0; i < widget.length && i < initialDigits.length; i++) {
      _controllers[i].text = initialDigits[i];
    }
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
    for (final node in _focusNodes) {
      node.addListener(_rebuild);
    }
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get value => _controllers.map((controller) => controller.text).join();

  void _handleChanged(int index, String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final controller = _controllers[index];

    if (digits.isEmpty) {
      controller.clear();
      widget.onChanged(value);
      setState(() {});
      return;
    }

    final digit = digits.substring(digits.length - 1);
    if (controller.text != digit) {
      controller.value = TextEditingValue(
        text: digit,
        selection: const TextSelection.collapsed(offset: 1),
      );
    }

    if (index < widget.length - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }

    final current = value;
    widget.onChanged(current);
    if (current.length == widget.length) {
      widget.onCompleted?.call(current);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 9.0;
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 6 * 54 + 5 * gap;
        final cellWidth =
            ((maxWidth - gap * (widget.length - 1)) / widget.length).clamp(
              42.0,
              58.0,
            );
        final cellHeight = cellWidth * 1.12;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (index) {
            final hasDigit = _controllers[index].text.isNotEmpty;
            final focused = _focusNodes[index].hasFocus;
            final borderColor = widget.hasError
                ? AppColors.danger
                : focused
                ? AppColors.blueDeep
                : AppColors.border;
            final background = widget.hasError
                ? AppColors.dangerSoft
                : hasDigit
                ? AppColors.blueDeep
                : const Color(0xFFF8FAFF);
            final textColor = hasDigit ? AppColors.white : AppColors.navy;

            return Padding(
              padding: EdgeInsets.only(
                right: index == widget.length - 1 ? 0 : gap,
              ),
              child: SizedBox(
                width: cellWidth,
                height: cellHeight,
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                  cursorColor: AppColors.blueDeep,
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    fillColor: background,
                    contentPadding: EdgeInsets.zero,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: widget.hasError
                            ? AppColors.danger
                            : AppColors.blueDeep,
                        width: 1.8,
                      ),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.borderSoft),
                    ),
                  ),
                  onChanged: (text) => _handleChanged(index, text),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
