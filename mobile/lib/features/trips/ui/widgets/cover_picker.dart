import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/photo_service.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../expenses/data/models/attachment.dart';
import '../../../expenses/data/models/expense.dart';
import '../../trip_strings.dart';

/// Shows the trip photo, with buttons to choose another or remove it.
class CoverPicker extends ConsumerWidget {
  const CoverPicker({
    required this.image,
    required this.onChosen,
    required this.onRemove,
    this.busy = false,
    this.errorText,
    super.key,
  });

  final Widget image;
  final ValueChanged<LocalPhoto> onChosen;

  /// Null while there is no chosen photo to remove.
  final VoidCallback? onRemove;
  final bool busy;
  final String? errorText;

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final source = await showAppSheet<PhotoSource>(
      context,
      (sheet) => AppSheet(
        title: TripStrings.coverTitle,
        message: TripStrings.coverNote,
        children: [
          AppButton(
            label: TripStrings.coverGallery,
            icon: Icons.photo_library_outlined,
            onPressed: () => Navigator.pop(sheet, PhotoSource.gallery),
          ),
          AppButton(
            label: TripStrings.coverCamera,
            icon: Icons.photo_camera_outlined,
            style: AppButtonStyle.secondary,
            onPressed: () => Navigator.pop(sheet, PhotoSource.camera),
          ),
        ],
      ),
    );
    if (source == null) return;
    final result = await ref.read(photoServiceProvider).pick(source);
    if (!context.mounted) return;
    switch (result) {
      case PhotoTaken(:final photo):
        onChosen(photo);
      case PhotoRefused():
        showMessage(context, TripStrings.coverRefused);
      case PhotoFailed():
        showMessage(context, TripStrings.coverFailed);
      case PhotoCancelled():
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Semantics(
          header: true,
          child: const Text(TripStrings.coverTitle, style: AppText.titleMd),
        ),
        ClipRRect(borderRadius: AppRadius.control, child: image),
        if (errorText != null) InfoBanner.error(errorText!),
        AppButton(
          label: onRemove == null
              ? TripStrings.coverChoose
              : TripStrings.coverChange,
          icon: Icons.add_photo_alternate_outlined,
          style: AppButtonStyle.secondary,
          loading: busy,
          onPressed: () => _choose(context, ref),
        ),
        if (onRemove != null)
          AppButton(
            label: TripStrings.coverRemove,
            style: AppButtonStyle.text,
            onPressed: busy ? null : onRemove,
          ),
      ],
    ),
  );
}
