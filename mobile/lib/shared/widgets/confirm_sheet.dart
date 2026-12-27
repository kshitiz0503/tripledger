import 'package:material_ui/material_ui.dart';

import 'app_button.dart';
import 'app_sheet.dart';
import 'app_text_field.dart';

/// What the user confirmed. [reason] is set only if the sheet asked for one.
class ConfirmResult {
  const ConfirmResult({this.reason});
  final String? reason;
}

/// Asks before an important action. Returns null if the user backs out.
///
/// Pass [reasonLabel] when the API needs a reason, such as deleting an expense.
Future<ConfirmResult?> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? reasonLabel,
  bool destructive = false,
}) {
  return showAppSheet<ConfirmResult>(
    context,
    (_) => _ConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      reasonLabel: reasonLabel,
      destructive: destructive,
    ),
  );
}

class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.reasonLabel,
    required this.destructive,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String? reasonLabel;
  final bool destructive;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    if (widget.reasonLabel == null) {
      Navigator.pop(context, const ConfirmResult());
      return;
    }
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Enter a reason.');
      return;
    }
    Navigator.pop(context, ConfirmResult(reason: reason));
  }

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: widget.title,
      message: widget.message,
      children: [
        if (widget.reasonLabel != null)
          AppTextField(
            label: widget.reasonLabel!,
            controller: _reason,
            errorText: _error,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        AppButton(
          label: widget.confirmLabel,
          onPressed: _confirm,
          style: widget.destructive
              ? AppButtonStyle.dangerSolid
              : AppButtonStyle.primary,
        ),
        AppButton(
          label: 'Cancel',
          onPressed: () => Navigator.pop(context),
          style: AppButtonStyle.secondary,
        ),
      ],
    );
  }
}
