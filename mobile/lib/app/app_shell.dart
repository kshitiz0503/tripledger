import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/theme/app_tokens.dart';
import 'app_strings.dart';
import 'routes.dart';

/// Bottom bar: Home, Expenses, Add (raised), Balances, Profile.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  /// Tapping the current tab returns to its first screen.
  void _open(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tab(int index, String label, IconData icon, IconData active) =>
        Expanded(
          child: _TabItem(
            label: label,
            icon: shell.currentIndex == index ? active : icon,
            selected: shell.currentIndex == index,
            onTap: () => _open(index),
          ),
        );

    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: _BarDecoration(
          color: c.card,
          line: c.outlineVariant.withValues(alpha: 0.7),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.sm,
              0,
              AppSpace.sm,
              AppSpace.xs,
            ),
            // Tab labels grow only as far as five tabs fit, as in the
            // platforms' own bars. The full label is always read aloud.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: (MediaQuery.sizeOf(context).width / 300).clamp(
                1,
                1.5,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  tab(0, AppStrings.home, Icons.home_outlined, Icons.home),
                  tab(
                    1,
                    AppStrings.expenses,
                    Icons.receipt_long_outlined,
                    Icons.receipt_long,
                  ),
                  Expanded(
                    child: _AddItem(
                      onTap: () => context.push(AppRoutes.addExpense),
                    ),
                  ),
                  tab(
                    2,
                    AppStrings.balances,
                    Icons.account_balance_wallet_outlined,
                    Icons.account_balance_wallet,
                  ),
                  tab(
                    3,
                    AppStrings.profile,
                    Icons.person_outline,
                    Icons.person,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Starts the bar a little below its top edge, so the Add button stands proud
/// of it while staying inside the area that receives taps.
class _BarDecoration extends Decoration {
  const _BarDecoration({required this.color, required this.line});

  final Color color;
  final Color line;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _BarPainter(this);
}

class _BarPainter extends BoxPainter {
  _BarPainter(this.decoration);

  final _BarDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final area = offset & configuration.size!;
    final bar = Rect.fromLTRB(
      area.left,
      area.top + AppSpace.md,
      area.right,
      area.bottom,
    );
    canvas
      ..drawRect(bar, Paint()..color = decoration.color)
      ..drawLine(bar.topLeft, bar.topRight, Paint()..color = decoration.line);
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = selected ? c.primary : c.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: InkResponse(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSize.iconLg, color: color),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: AppText.labelSm.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddItem extends StatelessWidget {
  const _AddItem({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: AppStrings.addExpense,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSize.touch,
              height: AppSize.touch,
              decoration: BoxDecoration(
                color: c.action,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.add, size: AppSize.iconLg, color: c.onAction),
            ),
            Text(
              AppStrings.add,
              style: AppText.labelSm.copyWith(color: c.primary),
            ),
          ],
        ),
      ),
    );
  }
}
