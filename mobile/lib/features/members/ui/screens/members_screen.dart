import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../balances/logic/balance_providers.dart';
import '../../../trips/data/models/trip.dart';
import '../../../trips/logic/trip_providers.dart';
import '../leave_trip.dart';
import '../../member_strings.dart';
import '../widgets/invite_list.dart';
import '../widgets/member_row.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(tripDetailProvider(tripId));
    final canManage =
        ref.watch(tripPermissionsProvider(tripId))?.canManageTrip ?? false;
    final trip = loaded.value;
    return AppScreen(
      header: ScreenHeader(
        title: MemberStrings.title,
        subtitle: trip == null
            ? null
            : MemberStrings.subtitle(trip.name, trip.memberCount),
        leading: const HeaderBackButton(),
        actions: [
          if (canManage)
            AppIconButton(
              icon: Icons.person_add_outlined,
              label: MemberStrings.inviteTitle,
              onPressed: () => context.push(AppRoutes.tripInvite(tripId)),
            ),
        ],
      ),
      children: [
        AsyncView(
          value: loaded,
          loadingLabel: MemberStrings.loading,
          errorTitle: MemberStrings.error,
          onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
          builder: (trip) => _content(context, ref, trip, canManage),
        ),
      ],
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    TripDetail trip,
    bool canManage,
  ) {
    final me = ref.watch(myIdProvider);
    final balances = ref.watch(balancesProvider(tripId)).value?.members ?? [];
    final nets = {for (final b in balances) b.userId: b.net};
    return [
      const SectionHeader(MemberStrings.membersAndRoles),
      RowGroup(
        children: [
          for (final member in trip.members)
            MemberRow(
              tripId: tripId,
              member: member,
              net: nets[member.userId],
              isMe: member.userId == me,
              canManage: canManage,
            ),
        ],
      ),
      if (canManage) ...[
        SectionHeader(
          MemberStrings.activeInvites,
          actionLabel: MemberStrings.invite,
          actionIcon: Icons.link,
          onAction: () => context.push(AppRoutes.tripInvite(tripId)),
        ),
        InviteList(tripId: tripId),
      ],
      if (!trip.isArchived)
        AppButton(
          label: MemberStrings.leaveNamed(trip.name),
          style: AppButtonStyle.danger,
          onPressed: () => leaveTrip(context, ref, trip),
        ),
    ];
  }
}
