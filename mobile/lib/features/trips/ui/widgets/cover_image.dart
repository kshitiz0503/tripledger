import 'package:material_ui/material_ui.dart';

import '../../../../core/models/cover_photo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/image_from_url.dart';
import '../../../expenses/data/models/attachment.dart';
import '../../../expenses/ui/widgets/photo_view.dart';
import '../../logic/trip_cover.dart';

/// The photo of a trip: the one its admin chose, or a built-in one that suits
/// the destination. Decoration only, so screen readers skip it.
class CoverImage extends StatelessWidget {
  const CoverImage({
    required this.destination,
    required this.name,
    this.cover,
    this.local,
    this.height = cardHeight,
    this.width,
    super.key,
  });

  final String destination;
  final String name;
  final CoverPhoto? cover;

  /// A photo just picked, before it is uploaded.
  final LocalPhoto? local;
  final double height;
  final double? width;

  static const cardHeight = 144.0;

  static const _pixels = 1080;

  @override
  Widget build(BuildContext context) {
    final ImageProvider? chosen = switch ((local, cover)) {
      (final photo?, _) => localImage(photo, cacheWidth: _pixels),
      (_, final photo?) => imageFromUrl(photo.url, cacheWidth: _pixels),
      _ => null,
    };
    final builtIn = Image.asset(
      TripCover.of(destination: destination, name: name).asset,
      height: height,
      width: width,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    if (chosen == null) return builtIn;
    return Image(
      image: chosen,
      height: height,
      width: width,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (context, child, frame, atOnce) => frame != null || atOnce
          ? child
          : Container(
              height: height,
              width: width,
              color: context.colors.surfaceHigh,
            ),
      errorBuilder: (_, _, _) => builtIn,
    );
  }
}
