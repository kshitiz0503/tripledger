import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      showDragHandle: true,
      sheetAnimationStyle: const AnimationStyle(
        duration: AppMotion.surfaceEnter,
        reverseDuration: AppMotion.surfaceExit,
        curve: AppMotion.enterCurve,
        reverseCurve: AppMotion.exitCurve,
      ),
      builder: builder,
    );

/// Contents of a bottom sheet. Moves up with the keyboard and can scroll.
class AppSheet extends StatelessWidget {
  const AppSheet({
    required this.title,
    required this.children,
    this.message,
    this.footer = const [],
    super.key,
  });

  final String title;
  final String? message;
  final List<Widget> children;

  /// Buttons that stay in view while a long sheet scrolls.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final end =
        AppSpace.xl +
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpace.page,
              0,
              AppSpace.page,
              footer.isEmpty ? end : AppSpace.md,
            ),
            child: _column([
              Semantics(
                header: true,
                child: Text(title, style: AppText.titleLg),
              ),
              if (message != null)
                Text(
                  message!,
                  style: AppText.bodyMd.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ...children,
            ]),
          ),
        ),
        if (footer.isNotEmpty) ...[
          const Divider(),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.md,
              AppSpace.page,
              end,
            ),
            child: _column(footer),
          ),
        ],
      ],
    );
  }

  Widget _column(List<Widget> children) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.md,
    children: children,
  );
}
