import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/screen_header.dart';

/// Layout shared by the screens shown before signing in.
class AuthPage extends StatelessWidget {
  const AuthPage({
    required IconData this.icon,
    required this.title,
    required this.message,
    required this.children,
    this.footer,
    super.key,
  });

  /// The sign-in screen: the logo, and no back button.
  const AuthPage.brand({
    required this.title,
    required this.message,
    required this.children,
    this.footer,
    super.key,
  }) : icon = null;

  final IconData? icon;
  final String title;
  final String message;
  final List<Widget> children;

  final String? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isBrand = icon == null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSize.maxContent),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.page,
                    vertical: AppSpace.xl,
                  ),
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.lg,
                      children: [
                        if (!isBrand)
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: HeaderBackButton(),
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: isBrand
                              ? const AppLogo(size: AppSize.statePanelIcon)
                              : Container(
                                  width: AppSize.touch,
                                  height: AppSize.touch,
                                  decoration: BoxDecoration(
                                    borderRadius: AppRadius.card,
                                    color: c.secondaryContainer,
                                  ),
                                  child: Icon(
                                    icon,
                                    color: c.onSecondaryContainer,
                                  ),
                                ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpace.xs,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: isBrand
                                    ? AppText.display
                                    : AppText.headlineLg,
                              ),
                            ),
                            Text(
                              message,
                              style: AppText.bodyMd.copyWith(
                                color: c.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        ...children,
                        if (footer != null) ...[
                          const Spacer(),
                          Text(
                            footer!,
                            textAlign: TextAlign.center,
                            style: AppText.bodySm.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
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
