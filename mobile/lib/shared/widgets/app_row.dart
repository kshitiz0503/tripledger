import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';

/// One line of a list: leading widget, title, subtitle and trailing widget.
class AppRow extends StatelessWidget {
  const AppRow({
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.trailing,
    this.onTap,
    super.key,
  });

  /// A row that opens another screen.
  AppRow.link({
    required this.title,
    required VoidCallback this.onTap,
    required IconData icon,
    this.subtitle,
    super.key,
  }) : leading = RowIcon(icon),
       subtitleWidget = null,
       trailing = const Icon(Icons.chevron_right, size: AppSize.iconMd);

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSize.touch),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          spacing: AppSpace.md,
          children: [
            ?leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.labelLg),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppText.bodySm.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ?subtitleWidget,
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
    return onTap == null
        ? row
        : MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: row),
            ),
          );
  }
}

class RowIcon extends StatelessWidget {
  const RowIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: AppSize.iconMd, color: context.colors.secondary);
}

/// A card of rows with lines between them.
class RowGroup extends StatelessWidget {
  const RowGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0)
            Divider(
              color: context.colors.outlineVariant.withValues(alpha: 0.4),
            ),
          child,
        ],
      ],
    ),
  );
}
