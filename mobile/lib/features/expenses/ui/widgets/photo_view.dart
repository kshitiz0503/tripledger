import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/image_from_url.dart';
import '../../../../shared/widgets/photo_thumbnail.dart';
import '../../data/models/attachment.dart';
import '../../logic/expense_form_data.dart';
import '../../logic/photo_providers.dart';

/// The image of a photo that is still on this phone.
ImageProvider localImage(LocalPhoto photo, {int? cacheWidth}) => imageFromUrl(
  photo.path.startsWith('asset:')
      ? photo.path
      : Uri.file(photo.path).toString(),
  cacheWidth: cacheWidth,
);

/// Small picture of a photo in the form, from the phone or the server.
class FormPhotoThumbnail extends ConsumerWidget {
  const FormPhotoThumbnail({
    required this.photo,
    required this.label,
    required this.size,
    super.key,
  });

  final FormPhoto photo;
  final String label;
  final double size;

  static const _pixels = 200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = photo.local;
    final ImageProvider? image;
    if (local != null) {
      image = localImage(local, cacheWidth: _pixels);
    } else {
      final link = ref.watch(photoLinkProvider(photo.attachment!.id)).value;
      image = link == null ? null : imageFromUrl(link.url, cacheWidth: _pixels);
    }
    return PhotoThumbnail(label: label, image: image, size: size);
  }
}
