import 'package:material_ui/material_ui.dart';

import 'app_button.dart';
import 'state_panel.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => StatePanel(
    icon: icon,
    title: title,
    message: message,
    actions: [
      if (actionLabel != null)
        AppButton(label: actionLabel!, onPressed: onAction, expand: false),
    ],
  );
}
