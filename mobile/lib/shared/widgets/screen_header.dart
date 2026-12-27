import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_button.dart';
import 'pinned_footer.dart';

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.leading,
    this.badge,
    this.actions = const [],
    super.key,
  });

  final String title;

  /// Small line above the title, such as the trip name.
  final String? eyebrow;
  final String? subtitle;
  final Widget? leading;

  /// A status or amount. Moves below the title when the text is large.
  final Widget? badge;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final muted = TextStyle(color: c.onSurfaceVariant);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(
          bottom: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.page,
          vertical: AppSpace.sm,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.amountField),
          child: Row(
            spacing: AppSpace.md,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eyebrow != null)
                      Text(eyebrow!, style: AppText.labelSm.merge(muted)),
                    Semantics(
                      header: true,
                      child: Text(title, style: AppText.headlineMd),
                    ),
                    if (subtitle != null)
                      Text(subtitle!, style: AppText.bodySm.merge(muted)),
                    if (context.isLargeText) ?badge,
                  ],
                ),
              ),
              if (!context.isLargeText) ?badge,
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

/// Back or close button for [ScreenHeader.leading].
class HeaderBackButton extends StatelessWidget {
  const HeaderBackButton({this.isClose = false, this.onPressed, super.key});

  final bool isClose;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: isClose ? Icons.close : Icons.arrow_back,
    label: isClose ? 'Close' : 'Back',
    onPressed: onPressed ?? () => Navigator.maybePop(context),
  );
}

/// Header plus a scrolling body, inside the safe area.
class AppScreen extends StatelessWidget {
  const AppScreen({
    required this.header,
    required this.children,
    this.onRefresh,
    super.key,
  });

  final Widget header;
  final List<Widget> children;

  /// Turns on pull to refresh.
  final Future<void> Function()? onRefresh;

  Widget _refreshable(Widget child) => onRefresh == null
      ? child
      : RefreshIndicator(
          onRefresh: () async {
            try {
              await onRefresh!();
            } on Exception catch (_) {
              // The screen shows the error itself, with a retry button.
            }
          },
          child: child,
        );

  @override
  Widget build(BuildContext context) {
    return FooterScaffold(
      body: SafeArea(
        // The page scrolls under the home indicator, with room at the end.
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSize.maxContent),
            child: Column(
              children: [
                header,
                Expanded(
                  child: _refreshable(
                    Builder(
                      builder: (context) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        // The bottom padding is 0 when there is a footer.
                        padding:
                            const EdgeInsets.all(AppSpace.page) +
                            EdgeInsets.only(
                              bottom: MediaQuery.paddingOf(context).bottom,
                            ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpace.lg,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
