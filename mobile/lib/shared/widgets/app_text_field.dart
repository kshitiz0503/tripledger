import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.icon,
    this.trailing,
    this.isPassword = false,
    this.enabled = true,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  }) : isAmount = false;

  /// Large rupee field. Read the value with `parseRupees`.
  const AppTextField.amount({
    required this.label,
    this.controller,
    this.errorText,
    this.enabled = true,
    this.textInputAction,
    this.onChanged,
    super.key,
  }) : isAmount = true,
       hint = '0',
       icon = null,
       trailing = null,
       isPassword = false,
       maxLines = 1,
       autofillHints = null,
       onSubmitted = null,
       keyboardType = const TextInputType.numberWithOptions(decimal: true);

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final IconData? icon;

  /// Shown beside the label, such as "Forgot password?".
  final Widget? trailing;
  final bool isPassword;
  final bool isAmount;
  final bool enabled;

  /// The field starts at one line and grows up to this.
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = widget.isAmount;
    final style = amount
        ? AppText.headlineLg.copyWith(color: c.primary)
        : AppText.bodyMd.copyWith(color: c.onSurface);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        Row(
          children: [
            Expanded(
              // The field already carries this label for screen readers.
              child: ExcludeSemantics(
                child: Text(widget.label, style: AppText.labelMd),
              ),
            ),
            ?widget.trailing,
          ],
        ),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: _hidden,
            autocorrect: !widget.isPassword,
            enableSuggestions: !widget.isPassword,
            minLines: 1,
            maxLines: widget.maxLines,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            autofillHints: widget.autofillHints,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            inputFormatters: amount
                ? [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))]
                : null,
            style: style,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: amount
                  ? style.copyWith(color: c.onSurfaceVariant)
                  : null,
              errorText: widget.errorText,
              fillColor: amount ? c.surfaceLow : null,
              constraints: BoxConstraints(
                minHeight: amount ? AppSize.amountField : AppSize.touch,
              ),
              prefixIcon: amount
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                      ),
                      child: Text(
                        '₹',
                        style: style.copyWith(color: c.onSurfaceVariant),
                      ),
                    )
                  : widget.icon == null
                  ? null
                  : Icon(
                      widget.icon,
                      size: AppSize.iconMd,
                      color: c.onSurfaceVariant,
                    ),
              prefixIconConstraints: amount ? const BoxConstraints() : null,
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: Icon(
                        _hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: AppSize.iconMd,
                        color: c.onSurfaceVariant,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
