import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

enum AppButtonStyle { primary, secondary, success, danger, dangerSolid, text }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    super.key,
  });

  final String label;

  /// Null shows the button as disabled.
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final IconData? icon;

  /// Blocks taps and shows progress, so a slow save cannot be sent twice.
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color fill, Color ink, Color? line) = switch (style) {
      AppButtonStyle.primary => (c.action, c.onAction, null),
      AppButtonStyle.secondary => (c.surfaceLow, c.onSurface, c.outlineVariant),
      AppButtonStyle.success => (AppColors.confirmed, AppColors.onStatus, null),
      AppButtonStyle.danger => (
        AppColors.disputedContainer,
        AppColors.onDisputedContainer,
        null,
      ),
      AppButtonStyle.dangerSolid => (
        AppColors.disputed,
        AppColors.onStatus,
        null,
      ),
      AppButtonStyle.text => (Colors.transparent, c.secondary, null),
    };
    final disabled = onPressed == null && !loading;

    final button = TextButton(
      onPressed: loading ? null : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: disabled ? c.surfaceContainer : fill,
        disabledBackgroundColor: loading ? fill : c.surfaceContainer,
        foregroundColor: ink,
        disabledForegroundColor: loading ? ink : c.onSurfaceVariant,
        textStyle: AppText.labelLg,
        minimumSize: const Size(AppSize.touch, AppSize.touch),
        padding: EdgeInsets.symmetric(
          horizontal: style == AppButtonStyle.text ? AppSpace.md : AppSpace.lg,
          vertical: AppSpace.md,
        ),
        side: line == null ? null : BorderSide(color: line),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpace.sm,
        children: [
          if (loading)
            SizedBox.square(
              dimension: AppSize.iconMd,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: ink,
                semanticsLabel: 'In progress',
              ),
            )
          else if (icon != null)
            Icon(icon, size: AppSize.iconMd),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Round outlined icon button used in headers. [label] is read aloud.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.badgeCount = 0,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Badge(
      isLabelVisible: badgeCount > 0,
      label: ExcludeSemantics(
        child: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
      ),
      backgroundColor: AppColors.disputed,
      textColor: AppColors.onStatus,
      textStyle: AppText.labelSm,
      largeSize: AppSize.iconMd,
      child: IconButton(
        onPressed: onPressed,
        tooltip: badgeCount > 0 ? '$label, $badgeCount unread' : label,
        icon: Icon(icon, size: AppSize.iconMd),
        style: IconButton.styleFrom(
          backgroundColor: c.card,
          foregroundColor: c.onSurface,
          minimumSize: const Size.square(AppSize.touch),
          side: BorderSide(color: c.outlineVariant),
          shape: const CircleBorder(),
        ),
      ),
    );
  }
}
