import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/money/money_format.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/info_banner.dart';
import '../../trips/data/models/trip.dart';
import '../logic/member_providers.dart';
import '../member_strings.dart';

/// Asks, warns about an unpaid balance, then leaves and returns to home.
Future<void> leaveTrip(
  BuildContext context,
  WidgetRef ref,
  TripDetail trip,
) async {
  final confirmed = await showConfirmSheet(
    context,
    title: MemberStrings.leaveTitle(trip.name),
    message: trip.myNet == 0
        ? MemberStrings.leaveSettled
        : MemberStrings.leaveUnsettled(formatPaise(trip.myNet, signed: true)),
    confirmLabel: MemberStrings.leave,
    destructive: true,
  );
  if (confirmed == null || !context.mounted) return;
  try {
    final actions = ref.read(memberActionsProvider);
    final router = GoRouter.of(context);
    await actions.leave(trip.id);
    router.go(AppRoutes.home);
  } on AppException catch (error) {
    if (context.mounted) showMessage(context, error.message);
  }
}
