import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';

enum PanelTone { neutral, success, warning, danger }

/// A centred message with an icon: results, empty lists and dead ends.
class StatePanel extends StatelessWidget {
  const StatePanel({
    required this.icon,
    required this.title,
    required this.message,
    this.tone = PanelTone.neutral,
    this.actions = const [],
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final PanelTone tone;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color fill, Color ink, Color? line) = switch (tone) {
      PanelTone.neutral => (c.surfaceLow, c.secondary, null),
      PanelTone.success => (
        AppColors.confirmedContainer,
        AppColors.onConfirmedContainer,
        AppColors.confirmed,
      ),
      PanelTone.warning => (
        AppColors.pendingContainer,
        AppColors.onPendingContainer,
        AppColors.pending,
      ),
      PanelTone.danger => (
        AppColors.disputedContainer,
        AppColors.onDisputedContainer,
        AppColors.disputed,
      ),
    };
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.xl),
      borderColor: line?.withValues(alpha: 0.4),
      child: Column(
        spacing: AppSpace.md,
        children: [
          Container(
            width: AppSize.statePanelIcon,
            height: AppSize.statePanelIcon,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            child: Icon(icon, size: AppSize.iconLg, color: ink),
          ),
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.titleLg,
              textAlign: TextAlign.center,
            ),
          ),
          Text(
            message,
            style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          ...actions,
        ],
      ),
    );
  }
}
