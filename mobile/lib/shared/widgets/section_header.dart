import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_button.dart';

/// Section title, with an optional text button at the end.
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final heading = Semantics(
      header: true,
      child: Text(title, style: AppText.titleLg),
    );
    if (actionLabel == null) return heading;
    final action = AppButton(
      label: actionLabel!,
      icon: actionIcon,
      style: AppButtonStyle.text,
      expand: false,
      onPressed: onAction,
    );
    return context.isLargeText
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, action],
          )
        : Row(
            children: [
              Expanded(child: heading),
              action,
            ],
          );
  }
}
