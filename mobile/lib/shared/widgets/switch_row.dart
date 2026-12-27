import 'package:material_ui/material_ui.dart';

import 'app_row.dart';

/// A setting. The whole row can be tapped.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;

  /// Null shows the setting as read only.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AppRow(
        title: title,
        subtitle: subtitle,
        leading: icon == null ? null : RowIcon(icon!),
        trailing: Switch(value: value, onChanged: onChanged),
      ),
    ),
  );
}
