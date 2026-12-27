import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../logic/auth_validation.dart';

/// Large field for a code from an email. The phone can fill it in.
class CodeField extends StatelessWidget {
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.xs,
    children: [
      // The field already carries this label for screen readers.
      ExcludeSemantics(child: Text(label, style: AppText.labelMd)),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          maxLength: AuthValidation.codeLength,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          textAlign: TextAlign.center,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (_) => onSubmitted?.call(),
          style: AppText.display.copyWith(letterSpacing: AppSpace.md),
          decoration: InputDecoration(
            counterText: '',
            errorText: errorText,
            fillColor: context.colors.surfaceLow,
          ),
        ),
      ),
    ],
  );
}
