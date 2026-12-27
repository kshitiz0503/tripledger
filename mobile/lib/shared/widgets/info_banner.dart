import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'state_panel.dart';

/// A short note inside a screen. Errors are announced to screen readers.
class InfoBanner extends StatelessWidget {
  const InfoBanner(
    this.message, {
    this.icon = Icons.info_outline,
    this.title,
    this.tone = PanelTone.neutral,
    super.key,
  });

  const InfoBanner.error(String message, {Key? key})
    : this(
        message,
        icon: Icons.error_outline,
        tone: PanelTone.danger,
        key: key,
      );

  final String message;
  final String? title;
  final IconData icon;
  final PanelTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color fill, Color ink, Color line) = switch (tone) {
      PanelTone.neutral => (
        c.surfaceLow,
        c.onSurface,
        c.outlineVariant.withValues(alpha: 0.6),
      ),
      PanelTone.success => (
        AppColors.confirmedContainer,
        AppColors.onConfirmedContainer,
        AppColors.confirmed.withValues(alpha: 0.4),
      ),
      PanelTone.warning => (
        AppColors.pendingContainer,
        AppColors.onPendingContainer,
        AppColors.pending.withValues(alpha: 0.4),
      ),
      PanelTone.danger => (
        AppColors.disputedContainer,
        AppColors.onDisputedContainer,
        AppColors.disputed.withValues(alpha: 0.4),
      ),
    };
    return Semantics(
      container: true,
      liveRegion: tone == PanelTone.danger,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: AppRadius.control,
          border: Border.all(color: line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.sm,
          children: [
            Icon(
              icon,
              size: AppSize.iconMd,
              color: tone == PanelTone.neutral ? c.secondary : ink,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xs / 2,
                children: [
                  if (title != null)
                    Text(title!, style: AppText.labelLg.copyWith(color: ink)),
                  Text(message, style: AppText.bodySm.copyWith(color: ink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A brief message at the bottom, after something worked.
void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
