import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/net_panel.dart';
import '../../../../shared/widgets/loading_state.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../balances/data/models/balances.dart';
import '../../../balances/logic/balance_providers.dart';
import '../../../expenses/ui/widgets/expense_tile.dart';
import '../../data/models/trip.dart';
import '../../logic/trip_providers.dart';
import '../../trip_strings.dart';
import '../widgets/cover_image.dart';
import '../widgets/member_grid.dart';
import '../widgets/trip_links.dart';

class TripDashboardScreen extends ConsumerStatefulWidget {
  const TripDashboardScreen({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<TripDashboardScreen> createState() =>
      _TripDashboardScreenState();
}

class _TripDashboardScreenState extends ConsumerState<TripDashboardScreen> {
  String get _tripId => widget.tripId;

  Future<void> _refresh() async {
    ref.invalidate(balancesProvider(_tripId));
    ref.invalidate(tripDetailProvider(_tripId));
    await ref.read(tripDetailProvider(_tripId).future);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tripDetailProvider(_tripId), (_, next) {
      // Remembered only once it has loaded, so a bad link is not remembered.
      if (next.hasValue && !next.hasError) {
        ref.read(currentTripProvider.notifier).open(_tripId);
      }
    });
    final loaded = ref.watch(tripDetailProvider(_tripId));
    final trip = loaded.value;
    return AppScreen(
      onRefresh: _refresh,
      header: ScreenHeader(
        title: trip?.name ?? TripStrings.trip,
        subtitle: trip == null
            ? null
            : '${AppDates.range(trip.startDate, trip.endDate)} · '
                  '${TripStrings.friends(trip.memberCount)}',
        leading: HeaderBackButton(onPressed: () => context.go(AppRoutes.home)),
        actions: [
          if (trip != null) ...[
            AppIconButton(
              icon: Icons.map_outlined,
              label: TripStrings.map,
              onPressed: () => context.push(AppRoutes.tripMap(_tripId)),
            ),
            AppIconButton(
              icon: Icons.settings_outlined,
              label: TripStrings.settings,
              onPressed: () => context.push(AppRoutes.tripSettings(_tripId)),
            ),
          ],
        ],
      ),
      children: [
        AsyncView(
          value: loaded,
          loadingLabel: TripStrings.loadingTrip,
          errorTitle: TripStrings.tripError,
          skeleton: SkeletonShape.trip,
          onRetry: _refresh,
          builder: _content,
        ),
      ],
    );
  }

  List<Widget> _content(TripDetail trip) {
    final balances = ref.watch(balancesProvider(_tripId)).value;
    final me = ref.watch(myIdProvider);
    final mine = balances?.members.where((m) => m.userId == me).firstOrNull;
    final manage = ref.watch(tripPermissionsProvider(_tripId))?.canManageTrip;
    return [
      if (trip.isArchived)
        const InfoBanner(
          TripStrings.archivedNote,
          icon: Icons.inventory_2_outlined,
        ),
      ClipRRect(
        borderRadius: AppRadius.card,
        child: CoverImage(
          destination: trip.destination,
          name: trip.name,
          cover: trip.cover,
        ),
      ),
      NetPanel(
        label: TripStrings.totalExpenses,
        paise: trip.totalSpent,
        facts: [
          (TripStrings.yourShare, mine == null ? '' : formatPaise(mine.share)),
          _netFact(trip.myNet),
        ],
      ),
      TripLinks(_tripId),
      SectionHeader(
        TripStrings.members(trip.memberCount),
        actionLabel: manage ?? false
            ? TripStrings.manageMembers
            : TripStrings.viewMembers,
        onAction: () => context.push(AppRoutes.tripMembers(_tripId)),
      ),
      MemberGrid(
        members: trip.activeMembers,
        myId: me,
        nets: {
          for (final m in balances?.members ?? const <MemberBalance>[])
            m.userId: m.net,
        },
      ),
      SectionHeader(
        TripStrings.recentExpenses,
        actionLabel: trip.expenseCount == 0 ? null : TripStrings.fullTimeline,
        onAction: () => context.go(AppRoutes.expenses),
      ),
      if (trip.latestExpenses.isEmpty)
        EmptyState(
          icon: Icons.receipt_long_outlined,
          title: TripStrings.noExpenses,
          message: TripStrings.noExpensesMessage,
          actionLabel: trip.isArchived ? null : TripStrings.addFirst,
          onAction: () => context.push(AppRoutes.addExpense),
        ),
      for (final expense in trip.latestExpenses)
        ExpenseTile(expense, showDate: true),
      const SizedBox(height: AppSpace.sm),
    ];
  }

  (String, String) _netFact(int net) => switch (net) {
    > 0 => (TripStrings.youAreOwed, formatPaise(net)),
    < 0 => (TripStrings.youOwe, formatPaise(-net)),
    _ => (TripStrings.settled, formatPaise(0)),
  };
}
