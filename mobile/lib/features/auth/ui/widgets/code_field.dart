import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../logic/auth_validation.dart';

/// One box for each digit of a code from an email.
///
/// The boxes are only drawn. A single clear field lies over them, so the phone
/// can fill the code in, and paste, delete and screen readers work as usual.
class CodeField extends StatefulWidget {
  const CodeField({
    required this.label,
    required this.controller,
    this.errorText,
    this.autofocus = false,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  static const _height = 56.0;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Digits are always added and deleted at the end.
  void _toEnd() => widget.controller.selection = TextSelection.collapsed(
    offset: widget.controller.text.length,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.xs,
    children: [
      // The field already carries this label for screen readers.
      ExcludeSemantics(child: Text(widget.label, style: AppText.labelMd)),
      Stack(
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focus]),
              builder: (context, _) => _boxes(),
            ),
          ),
          Positioned.fill(child: _input()),
        ],
      ),
      if (widget.errorText case final error?)
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: AppText.bodySm.copyWith(color: context.colors.negative),
          ),
        ),
    ],
  );

  Widget _boxes() {
    final digits = widget.controller.text;
    // With all digits in, the last box stays marked.
    final next = digits.length.clamp(0, AuthValidation.codeLength - 1);
    return Row(
      spacing: AppSpace.sm,
      children: [
        for (var i = 0; i < AuthValidation.codeLength; i++)
          Expanded(
            child: _DigitBox(
              i < digits.length ? digits[i] : '',
              height: _height,
              active: _focus.hasFocus && i == next,
              hasError: widget.errorText != null,
            ),
          ),
      ],
    );
  }

  Widget _input() => Semantics(
    label: widget.label,
    child: TextField(
      controller: widget.controller,
      focusNode: _focus,
      autofocus: widget.autofocus,
      maxLength: AuthValidation.codeLength,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onTap: _toEnd,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      showCursor: false,
      textAlignVertical: TextAlignVertical.center,
      style: AppText.headlineLg.copyWith(color: Colors.transparent),
      decoration: const InputDecoration(
        counterText: '',
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
      ),
    ),
  );
}

class _DigitBox extends StatelessWidget {
  const _DigitBox(
    this.digit, {
    required this.height,
    required this.active,
    required this.hasError,
  });

  final String digit;
  final double height;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final border = hasError
        ? c.negative
        : active
        ? c.secondary
        : c.outlineVariant;
    return AnimatedContainer(
      duration: AppMotion.stateChange,
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: c.surfaceLow,
        borderRadius: AppRadius.control,
        border: Border.all(color: border, width: active ? 2 : 1),
      ),
      // Shrinks very large text to fit the box.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          digit,
          style: AppText.headlineLg.copyWith(color: c.onSurface),
        ),
      ),
    );
  }
}
