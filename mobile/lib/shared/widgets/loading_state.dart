import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';

/// Placeholder rows. They do not pulse: the design system rules out looping
/// animation.
class LoadingState extends StatelessWidget {
  const LoadingState({required this.label, this.rows = 3, super.key});

  /// Read aloud, such as "Loading expenses".
  final String label;
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      liveRegion: true,
      container: true,
      child: Column(
        spacing: AppSpace.md,
        children: [for (var i = 0; i < rows; i++) const _SkeletonRow()],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget bar(double widthFactor, Color color) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: AppSpace.md,
        decoration: BoxDecoration(color: color, borderRadius: AppRadius.sm),
      ),
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        spacing: AppSpace.md,
        children: [
          Container(
            width: AppSize.thumbnail,
            height: AppSize.thumbnail,
            decoration: BoxDecoration(
              color: c.surfaceContainer,
              borderRadius: AppRadius.thumbnail,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [bar(0.6, c.surfaceContainer), bar(0.4, c.surfaceLow)],
            ),
          ),
        ],
      ),
    );
  }
}
