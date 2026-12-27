import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/photo_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../data/models/attachment.dart';
import '../../data/models/expense.dart';
import '../../expense_strings.dart';
import '../widgets/photo_view.dart';

/// Take or choose one photo. Closes with a [LocalPhoto].
class CapturePhotoScreen extends ConsumerStatefulWidget {
  const CapturePhotoScreen({this.start, super.key});

  /// Opens in the state after this result. Used by the gallery.
  final PhotoResult? start;

  @override
  ConsumerState<CapturePhotoScreen> createState() => _CapturePhotoScreenState();
}

class _CapturePhotoScreenState extends ConsumerState<CapturePhotoScreen> {
  late LocalPhoto? _photo = switch (widget.start) {
    PhotoTaken(:final photo) => photo,
    _ => null,
  };
  late bool _refused = widget.start is PhotoRefused;
  late bool _failed = widget.start is PhotoFailed;
  bool _busy = false;

  Future<void> _pick(PhotoSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await ref.read(photoServiceProvider).pick(source);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _refused = result is PhotoRefused;
      _failed = result is PhotoFailed;
      if (result is PhotoTaken) _photo = result.photo;
    });
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return AppScreen(
      header: const ScreenHeader(
        title: ExpenseStrings.photoTitle,
        subtitle: ExpenseStrings.photoSubtitle,
        leading: HeaderBackButton(),
      ),
      children: [
        if (_refused)
          StatePanel(
            icon: Icons.no_photography_outlined,
            tone: PanelTone.danger,
            title: ExpenseStrings.refusedTitle,
            message: ExpenseStrings.refusedMessage,
            actions: [
              AppButton(
                label: ExpenseStrings.openSettings,
                style: AppButtonStyle.secondary,
                onPressed: ref.read(locationServiceProvider).openSettings,
              ),
            ],
          )
        else
          _Preview(photo),
        if (_failed) const InfoBanner.error(ExpenseStrings.photoFailed),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              const Text(ExpenseStrings.photoSource, style: AppText.labelMd),
              AppButton(
                label: ExpenseStrings.camera,
                icon: Icons.photo_camera_outlined,
                style: photo == null
                    ? AppButtonStyle.primary
                    : AppButtonStyle.secondary,
                loading: _busy,
                onPressed: () => _pick(PhotoSource.camera),
              ),
              AppButton(
                label: ExpenseStrings.gallery,
                icon: Icons.photo_library_outlined,
                style: AppButtonStyle.secondary,
                onPressed: _busy ? null : () => _pick(PhotoSource.gallery),
              ),
            ],
          ),
        ),
        if (photo != null) ...[
          _Details(photo),
          PinnedFooter(
            children: [
              AppButton(
                label: ExpenseStrings.usePhoto,
                icon: Icons.check,
                onPressed: () => Navigator.pop(context, photo),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.photo);

  final LocalPhoto? photo;

  static const _height = 288.0;
  static const _pixels = 1200;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        borderRadius: AppRadius.card,
      ),
      child: photo == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpace.md,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: AppSize.statePanelIcon,
                      color: c.secondary,
                    ),
                    const Text(
                      ExpenseStrings.photoPrompt,
                      style: AppText.bodyMd,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : Image(
              image: localImage(photo!, cacheWidth: _pixels),
              height: _height,
              fit: BoxFit.contain,
              semanticLabel: ExpenseStrings.proofPhoto,
              errorBuilder: (_, _, _) => const SizedBox(height: _height),
            ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.photo);

  final LocalPhoto photo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      RowGroup(
        children: [
          AppRow(
            title: ExpenseStrings.photoSource,
            subtitle: photo.source == PhotoSource.camera
                ? ExpenseStrings.camera
                : ExpenseStrings.gallery,
          ),
          AppRow(
            title: ExpenseStrings.taken,
            subtitle: photo.capturedAt == null
                ? ExpenseStrings.unknownTime
                : AppDates.dayTime(photo.capturedAt!),
          ),
          AppRow(
            title: ExpenseStrings.size,
            subtitle: '${(photo.size / 1024).ceil()} KB',
          ),
        ],
      ),
      const InfoBanner(ExpenseStrings.photoContext),
    ],
  );
}
