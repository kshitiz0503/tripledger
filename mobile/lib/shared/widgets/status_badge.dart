import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

/// Everything a badge can say about an expense. "Edited" and "Deleted" are
/// extra labels, so an expense can show one of them beside its status.
enum StatusKind {
  pending('Pending', Icons.schedule),
  confirmed('Confirmed', Icons.check_circle_outline),
  disputed('Disputed', Icons.error_outline),
  recorded('Recorded', Icons.receipt_long_outlined),
  edited('Edited', Icons.edit_outlined),
  deleted('Deleted', Icons.delete_outline);

  const StatusKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.kind, {this.text, this.showIcon = false, super.key});

  final StatusKind kind;

  /// Replaces the default word, such as "1 pending".
  final String? text;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color fill, Color ink) = switch (kind) {
      StatusKind.pending => (
        AppColors.pendingContainer,
        AppColors.onPendingContainer,
      ),
      StatusKind.confirmed => (
        AppColors.confirmedContainer,
        AppColors.onConfirmedContainer,
      ),
      StatusKind.disputed || StatusKind.deleted => (
        AppColors.disputedContainer,
        AppColors.onDisputedContainer,
      ),
      StatusKind.recorded || StatusKind.edited => (c.surfaceHigh, c.onSurface),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: fill, borderRadius: AppRadius.full),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xs / 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.xs,
          children: [
            if (showIcon) Icon(kind.icon, size: AppSize.iconSm, color: ink),
            Flexible(
              child: Text(
                text ?? kind.label,
                style: AppText.labelSm.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
