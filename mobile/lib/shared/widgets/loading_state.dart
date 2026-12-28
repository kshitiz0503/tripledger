import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';

/// The shape of what is about to appear.
enum SkeletonShape {
  /// Rows with a small picture, such as expenses.
  rows,

  /// The balance panel and trip cards on Home.
  trips,

  /// A photo, a panel and rows, as on a trip's page.
  trip,
}

/// Grey shapes with a light moving over them, while something loads.
class LoadingState extends StatelessWidget {
  const LoadingState({
    required this.label,
    this.rows = 3,
    this.shape = SkeletonShape.rows,
    super.key,
  });

  /// Read aloud, such as "Loading expenses".
  final String label;
  final int rows;
  final SkeletonShape shape;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    container: true,
    child: _Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: switch (shape) {
          SkeletonShape.rows => _rows(rows),
          SkeletonShape.trips => const [
            _Block(height: 132),
            _TripCardSkeleton(),
            _TripCardSkeleton(),
          ],
          SkeletonShape.trip => [
            const _Block(height: 140),
            const _Block(height: 132),
            ..._rows(rows),
          ],
        },
      ),
    ),
  );

  static List<Widget> _rows(int count) => [
    for (var i = 0; i < count; i++) const _SkeletonRow(),
  ];
}

/// Moves a soft light across [child]. Stands still with "reduce motion" on.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.child});

  final Widget child;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _move.stop();
    } else if (!_move.isAnimating) {
      _move.repeat();
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final light = context.colors.secondary;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _move,
        child: widget.child,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-3 + 4 * _move.value, -0.3),
            end: Alignment(-1 + 4 * _move.value, 0.3),
            colors: [
              light.withValues(alpha: 0),
              light.withValues(alpha: 0.14),
              light.withValues(alpha: 0),
            ],
          ).createShader(bounds),
          child: child,
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: AppRadius.card,
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.widthFactor);

  final double widthFactor;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: Alignment.centerLeft,
    widthFactor: widthFactor,
    child: Container(
      height: AppSpace.md,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: AppRadius.sm,
      ),
    ),
  );
}

class _TripCardSkeleton extends StatelessWidget {
  const _TripCardSkeleton();

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: context.colors.surfaceContainer,
          child: const SizedBox(height: 140),
        ),
        const Padding(
          padding: EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [_Bar(0.55), _Bar(0.8), _Bar(0.35)],
          ),
        ),
      ],
    ),
  );
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Row(
      spacing: AppSpace.md,
      children: [
        Container(
          width: AppSize.thumbnail,
          height: AppSize.thumbnail,
          decoration: BoxDecoration(
            color: context.colors.surfaceContainer,
            borderRadius: AppRadius.thumbnail,
          ),
        ),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [_Bar(0.6), _Bar(0.4)],
          ),
        ),
      ],
    ),
  );
}
