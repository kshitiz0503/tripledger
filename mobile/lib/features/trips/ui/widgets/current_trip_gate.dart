import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../data/models/trip.dart';
import '../../logic/trip_providers.dart';
import '../../trip_strings.dart';
import 'cover_image.dart';

/// Gives a tab the trip opened most recently, or asks the user to choose one.
class CurrentTripGate extends ConsumerWidget {
  const CurrentTripGate({
    required this.title,
    required this.builder,
    this.leading,
    super.key,
  });

  final String title;
  final Widget? leading;
  final Widget Function(String tripId) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripId = ref.watch(currentTripProvider);
    // The key gives each trip its own search text, scroll position and form.
    if (tripId != null) {
      return KeyedSubtree(key: ValueKey(tripId), child: builder(tripId));
    }
    return AppScreen(
      header: ScreenHeader(title: title, leading: leading),
      children: [
        AsyncView(
          value: ref.watch(tripListProvider),
          loadingLabel: TripStrings.loadingTrips,
          errorTitle: TripStrings.tripsError,
          onRetry: () => ref.invalidate(tripListProvider),
          builder: (all) {
            final trips = [
              for (final trip in all)
                if (trip.status != TripStatus.archived) trip,
            ];
            if (trips.isEmpty) {
              return [
                EmptyState(
                  icon: Icons.luggage_outlined,
                  title: TripStrings.noTripsTitle,
                  message: TripStrings.noTripsMessage,
                  actionLabel: TripStrings.createTrip,
                  onAction: () => context.push(AppRoutes.createTrip),
                ),
              ];
            }
            return [
              const InfoBanner(
                TripStrings.chooseTripMessage,
                title: TripStrings.chooseTripTitle,
              ),
              RowGroup(
                children: [
                  for (final trip in trips)
                    AppRow(
                      leading: ClipRRect(
                        borderRadius: AppRadius.thumbnail,
                        child: CoverImage(
                          destination: trip.destination,
                          name: trip.name,
                          cover: trip.cover,
                          width: AppSize.statePanelIcon,
                          height: AppSize.thumbnail,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        size: AppSize.iconMd,
                      ),
                      title: trip.name,
                      subtitle: AppDates.range(trip.startDate, trip.endDate),
                      onTap: () =>
                          ref.read(currentTripProvider.notifier).open(trip.id),
                    ),
                ],
              ),
            ];
          },
        ),
      ],
    );
  }
}
