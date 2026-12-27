import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/image_from_url.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../logic/photo_providers.dart';
import '../../timeline_strings.dart';

/// A proof photo at full size. Pinch to zoom.
class PhotoViewerScreen extends ConsumerWidget {
  const PhotoViewerScreen({
    required this.attachmentId,
    required this.number,
    super.key,
  });

  final String attachmentId;
  final int number;

  static const _maxZoom = 5.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(photoLinkProvider(attachmentId));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: TimelineStrings.photo(number),
              leading: const HeaderBackButton(isClose: true),
            ),
            Expanded(
              child: link.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpace.page),
                  child: ErrorState(
                    title: TimelineStrings.detailsError,
                    message: AppException.messageOf(error),
                    onRetry: () =>
                        ref.invalidate(photoLinkProvider(attachmentId)),
                  ),
                ),
                data: (link) => InteractiveViewer(
                  maxScale: _maxZoom,
                  child: SizedBox.expand(
                    child: Image(
                      image: imageFromUrl(link.url),
                      fit: BoxFit.contain,
                      semanticLabel: TimelineStrings.photo(number),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
