import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/trip.dart';
import '../../logic/trip_providers.dart';
import '../../trip_strings.dart';
import 'cover_image.dart';

/// A trip on the home screen, with a photo that suits its destination.
class TripCard extends StatelessWidget {
  const TripCard({
    required this.data,
    required this.myId,
    required this.onTap,
    super.key,
  });

  final TripCardData data;
  final String myId;
  final VoidCallback onTap;

  static const _maxAvatars = 5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final trip = data.trip;
    return MergeSemantics(
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CoverImage(
              destination: trip.destination,
              name: trip.name,
              cover: trip.cover,
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.md,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpace.sm,
                    children: [
                      Text(trip.name, style: AppText.titleLg),
                      MoneyText(trip.totalSpent, style: AppText.titleMd),
                    ],
                  ),
                  Text(
                    '${AppDates.range(trip.startDate, trip.endDate)} · '
                    '${TripStrings.friends(trip.memberCount)}',
                    style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
                  ),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: [
                      ExcludeSemantics(
                        child: Wrap(
                          spacing: AppSpace.xs,
                          children: [
                            for (final member in data.members.take(_maxAvatars))
                              MemberAvatar(
                                name: member.name,
                                isMe: member.userId == myId,
                                size: AppSize.avatarSm,
                              ),
                          ],
                        ),
                      ),
                      Wrap(
                        spacing: AppSpace.xs,
                        runSpacing: AppSpace.xs,
                        children: _badges(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _badges() => [
    if (data.trip.status == TripStatus.past)
      const StatusBadge(StatusKind.recorded, text: TripStrings.past),
    if (data.pending > 0)
      StatusBadge(
        StatusKind.pending,
        text: '${data.pending} pending',
        showIcon: true,
      ),
    if (data.disputed > 0)
      StatusBadge(
        StatusKind.disputed,
        text: '${data.disputed} disputed',
        showIcon: true,
      ),
    if (data.trip.expenseCount == 0)
      const StatusBadge(StatusKind.recorded, text: TripStrings.noExpenses)
    else if (data.confirmed == data.trip.expenseCount)
      const StatusBadge(
        StatusKind.confirmed,
        text: TripStrings.allConfirmed,
        showIcon: true,
      ),
  ];
}
