import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/image_from_url.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/photo_thumbnail.dart';
import '../../../map/map_strings.dart';
import '../../data/models/expense.dart';
import '../../logic/photo_providers.dart';
import '../../timeline_strings.dart';
import '../screens/photo_viewer_screen.dart';

/// Photos, place and time.
class ProofSection extends StatelessWidget {
  const ProofSection(this.expense, {super.key});

  final Expense expense;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            TimelineStrings.proof(expense.attachments.length),
            style: AppText.titleMd,
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final size = (box.maxWidth - AppSpace.md) / 2;
            return Wrap(
              spacing: AppSpace.md,
              runSpacing: AppSpace.md,
              children: [
                for (final (i, photo) in expense.attachments.indexed)
                  _Photo(photo: photo, number: i + 1, size: size),
              ],
            );
          },
        ),
        _PlaceAndTime(expense),
        if (expense.location.hasGps && !expense.isDeleted)
          AppButton(
            label: MapStrings.view,
            icon: Icons.map_outlined,
            style: AppButtonStyle.text,
            onPressed: () => context.push(
              AppRoutes.tripMap(expense.tripId, expenseId: expense.id),
            ),
          ),
        Text(
          TimelineStrings.context,
          style: AppText.bodySm.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class _Photo extends ConsumerWidget {
  const _Photo({required this.photo, required this.number, required this.size});

  final AttachmentRef photo;
  final int number;
  final double size;

  static const _pixels = 600;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = ref.watch(photoLinkProvider(photo.id)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.xs,
      children: [
        PhotoThumbnail(
          label: '${TimelineStrings.openPhoto} $number',
          size: size,
          image: link == null
              ? null
              : imageFromUrl(link.url, cacheWidth: _pixels),
          onTap: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  PhotoViewerScreen(attachmentId: photo.id, number: number),
            ),
          ),
        ),
        Text(
          photo.source == PhotoSource.camera
              ? TimelineStrings.camera
              : TimelineStrings.gallery,
          style: AppText.monoSm.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PlaceAndTime extends StatelessWidget {
  const _PlaceAndTime(this.expense);

  final Expense expense;

  String _coordinate(double value, String positive, String negative) =>
      '${value.abs().toStringAsFixed(4)}° ${value < 0 ? negative : positive}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final place = expense.location;
    final lines = [
      (
        Icons.location_on_outlined,
        switch (place.source) {
          LocationSource.none => TimelineStrings.noPlace,
          LocationSource.manual =>
            '${place.address} · ${TimelineStrings.typedPlace}',
          LocationSource.gps => [
            ?place.address,
            '${_coordinate(place.latitude!, 'N', 'S')}, '
                '${_coordinate(place.longitude!, 'E', 'W')}'
                '${place.accuracyM == null ? '' : ' (within ${place.accuracyM!.ceil()} m)'}',
          ].join('\n'),
        },
      ),
      (
        Icons.schedule,
        '${TimelineStrings.recordedAt} '
            '${AppDates.dayTime(expense.recordedAt)}',
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: c.surfaceLow,
        borderRadius: AppRadius.control,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.sm,
        children: [
          for (final (icon, text) in lines)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [
                Icon(icon, size: AppSize.iconMd, color: c.secondary),
                Expanded(child: Text(text, style: AppText.bodySm)),
              ],
            ),
          if (place.source == LocationSource.gps && place.address != null)
            Text(
              TimelineStrings.osmCredit,
              style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
