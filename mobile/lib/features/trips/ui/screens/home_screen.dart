import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/net_panel.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../expenses/ui/widgets/expense_tile.dart';
import '../../../notifications/logic/notification_providers.dart';
import '../../logic/trip_providers.dart';
import '../../trip_strings.dart';
import '../widgets/join_sheet.dart';
import '../widgets/trip_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(sessionProvider)?.user.name ?? '';
    return AppScreen(
      onRefresh: () => ref.refresh(tripListProvider.future),
      header: ScreenHeader(
        eyebrow: TripStrings.welcome(name),
        title: TripStrings.yourTrips,
        leading: const AppLogo(),
        actions: [
          if (ref.watch(currentTripProvider) case final tripId?)
            AppIconButton(
              icon: Icons.map_outlined,
              label: TripStrings.map,
              onPressed: () => context.push(AppRoutes.tripMap(tripId)),
            ),
          if (ref.watch(featureFlagsProvider).notifications)
            AppIconButton(
              icon: Icons.notifications_outlined,
              label: TripStrings.notifications,
              badgeCount: ref.watch(unreadCountProvider),
              onPressed: () => context.push(AppRoutes.notifications),
            ),
        ],
      ),
      children: [
        AsyncView(
          value: ref.watch(homeOverviewProvider),
          loadingLabel: TripStrings.loadingTrips,
          errorTitle: TripStrings.tripsError,
          skeleton: SkeletonShape.trips,
          onRetry: () => ref.invalidate(tripListProvider),
          builder: (overview) => overview.trips.isEmpty
              ? [const _NoTrips(), ..._archived(context, overview)]
              : _content(context, ref, overview),
        ),
      ],
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    HomeOverview overview,
  ) => [
    NetPanel(
      label: TripStrings.netAcrossTrips,
      paise: overview.net,
      isNet: true,
      action: AppButton(
        label: TripStrings.settleUp,
        style: AppButtonStyle.secondary,
        expand: false,
        onPressed: () => context.go(AppRoutes.balances),
      ),
      facts: [
        (TripStrings.confirmed, '${overview.confirmed}'),
        (TripStrings.pending, '${overview.pending}'),
        (TripStrings.disputed, '${overview.disputed}'),
      ],
    ),
    if (overview.toConfirm.isNotEmpty) ...[
      const SectionHeader(TripStrings.toConfirm),
      for (final expense in overview.toConfirm)
        ExpenseTile(expense, showDate: true),
    ],
    SectionHeader(
      TripStrings.yourTripsCount(overview.trips.length),
      actionLabel: TripStrings.newTrip,
      actionIcon: Icons.add,
      onAction: () => context.push(AppRoutes.createTrip),
    ),
    for (final data in overview.trips)
      TripCard(
        data: data,
        myId: ref.watch(myIdProvider),
        onTap: () => context.go(AppRoutes.trip(data.trip.id)),
      ),
    AppButton(
      label: TripStrings.joinWithInvite,
      icon: Icons.link,
      style: AppButtonStyle.secondary,
      onPressed: () => showJoinSheet(context),
    ),
    ..._archived(context, overview),
  ];

  List<Widget> _archived(BuildContext context, HomeOverview overview) => [
    if (overview.archived.isNotEmpty) ...[
      const SectionHeader(TripStrings.archivedTrips),
      RowGroup(
        children: [
          for (final trip in overview.archived)
            AppRow.link(
              icon: Icons.inventory_2_outlined,
              title: trip.name,
              subtitle: AppDates.range(trip.startDate, trip.endDate),
              onTap: () => context.go(AppRoutes.trip(trip.id)),
            ),
        ],
      ),
    ],
  ];
}

class _NoTrips extends StatelessWidget {
  const _NoTrips();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.sm),
    child: StatePanel(
      icon: Icons.luggage_outlined,
      title: TripStrings.noTripsTitle,
      message: TripStrings.noTripsMessage,
      actions: [
        AppButton(
          label: TripStrings.createTrip,
          icon: Icons.add,
          onPressed: () => context.push(AppRoutes.createTrip),
        ),
        AppButton(
          label: TripStrings.joinWithInvite,
          icon: Icons.link,
          style: AppButtonStyle.secondary,
          onPressed: () => showJoinSheet(context),
        ),
      ],
    ),
  );
}
