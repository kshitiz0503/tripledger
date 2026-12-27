import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

class PhotoThumbnail extends StatelessWidget {
  const PhotoThumbnail({
    required this.label,
    this.image,
    this.fallbackIcon = Icons.receipt_long_outlined,
    this.size = AppSize.thumbnail,
    this.onTap,
    super.key,
  });

  /// Read aloud, such as "Receipt for Dinner".
  final String label;

  /// Without an image, or if it fails to load, [fallbackIcon] is shown.
  final ImageProvider? image;
  final IconData fallbackIcon;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fallback = Icon(fallbackIcon, size: AppSize.iconMd, color: c.primary);
    final box = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      foregroundDecoration: BoxDecoration(
        borderRadius: AppRadius.thumbnail,
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
      ),
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        borderRadius: AppRadius.thumbnail,
      ),
      child: image == null
          ? fallback
          : Image(
              image: image!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
    return Semantics(
      label: label,
      image: true,
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: onTap == null
          ? box
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSize.touch,
                  minHeight: AppSize.touch,
                ),
                child: Center(widthFactor: 1, heightFactor: 1, child: box),
              ),
            ),
    );
  }
}
