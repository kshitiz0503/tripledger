import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/attachment.dart';
import '../../data/models/expense.dart';
import '../../logic/expense_form_data.dart';
import '../../expense_strings.dart';
import '../screens/capture_photo_screen.dart';
import 'photo_view.dart';

/// Proof photos. At least one is always required.
class EvidenceCard extends StatelessWidget {
  const EvidenceCard({
    required this.photos,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final List<FormPhoto> photos;
  final ValueChanged<List<FormPhoto>> onChanged;
  final String? errorText;

  Future<void> _add(BuildContext context) async {
    final photo = await Navigator.push<LocalPhoto>(
      context,
      MaterialPageRoute(builder: (_) => const CapturePhotoScreen()),
    );
    if (photo != null) onChanged([...photos, FormPhoto.local(photo)]);
  }

  @override
  Widget build(BuildContext context) => AppCard(
    borderColor: errorText == null ? null : context.colors.negative,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Wrap(
          spacing: AppSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: const Text(
                ExpenseStrings.evidence,
                style: AppText.titleMd,
              ),
            ),
            const StatusBadge(
              StatusKind.disputed,
              text: ExpenseStrings.required,
            ),
          ],
        ),
        for (final (i, photo) in photos.indexed)
          _PhotoRow(
            photo: photo,
            number: i + 1,
            onRemove: () =>
                onChanged([...photos.take(i), ...photos.skip(i + 1)]),
          ),
        if (photos.isEmpty)
          _AddPhoto(onTap: () => _add(context))
        else if (photos.length < ExpenseFormData.maxPhotos)
          AppButton(
            label: ExpenseStrings.addAnother,
            icon: Icons.add_a_photo_outlined,
            style: AppButtonStyle.secondary,
            onPressed: () => _add(context),
          ),
        if (errorText != null)
          Text(
            errorText!,
            style: AppText.bodySm.copyWith(color: context.colors.negative),
          ),
      ],
    ),
  );
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.photo,
    required this.number,
    required this.onRemove,
  });

  final FormPhoto photo;
  final int number;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.md,
    children: [
      FormPhotoThumbnail(
        photo: photo,
        label: ExpenseStrings.photoNumber(number),
        size: AppSize.statePanelIcon,
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ExpenseStrings.photoNumber(number), style: AppText.labelLg),
            Text(
              photo.source == PhotoSource.camera
                  ? ExpenseStrings.camera
                  : ExpenseStrings.gallery,
              style: AppText.monoSm.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: '${ExpenseStrings.removePhoto} $number',
        icon: const Icon(Icons.delete_outline),
        onPressed: onRemove,
      ),
    ],
  );
}

class _AddPhoto extends StatelessWidget {
  const _AddPhoto({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: c.surfaceLow,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.control,
            side: BorderSide(color: c.outlineVariant),
          ),
          child: InkWell(
            borderRadius: AppRadius.control,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Column(
                spacing: AppSpace.xs,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: AppSize.iconXl,
                    color: c.secondary,
                  ),
                  const Text(
                    ExpenseStrings.addPhoto,
                    style: AppText.labelLg,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    ExpenseStrings.addPhotoNote,
                    style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
