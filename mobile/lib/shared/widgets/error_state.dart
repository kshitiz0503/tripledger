import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_button.dart';
import 'app_card.dart';

class ErrorState extends StatelessWidget {
  const ErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      container: true,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpace.xl),
        borderColor: c.negative.withValues(alpha: 0.4),
        child: Column(
          spacing: AppSpace.md,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: AppSize.iconXl,
              color: c.negative,
            ),
            Text(title, style: AppText.titleLg, textAlign: TextAlign.center),
            Text(
              message,
              style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            AppButton(
              label: 'Try again',
              onPressed: onRetry,
              style: AppButtonStyle.dangerSolid,
              expand: false,
            ),
          ],
        ),
      ),
    );
  }
}
