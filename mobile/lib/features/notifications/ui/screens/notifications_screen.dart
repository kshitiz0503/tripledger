import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/data/clock.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/app_notification.dart';
import '../../logic/notification_providers.dart';
import '../../notification_strings.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen>
    with SubmitState {
  NotificationsController get _controller =>
      ref.read(notificationsProvider.notifier);

  Future<void> _open(AppNotification item) async {
    final router = GoRouter.of(context);
    if (item.isUnread) {
      // Opening matters more than the read mark, so a failure is ignored.
      _controller.markRead(item.id).onError<AppException>((_, _) {}).ignore();
    }
    switch (item.type) {
      // The trip can no longer be opened.
      case NotificationType.memberRemoved:
        break;
      case NotificationType.settlementRecorded ||
          NotificationType.settlementCancelled:
        await router.push(AppRoutes.repayments(item.tripId));
      case NotificationType.expenseDeleted:
        router.go(AppRoutes.trip(item.tripId));
      case _ when item.expenseId != null:
        await router.push(AppRoutes.expense(item.expenseId!));
      case _:
        router.go(AppRoutes.trip(item.tripId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(notificationsProvider);
    return AppScreen(
      onRefresh: () => ref.refresh(notificationsProvider.future),
      header: const ScreenHeader(
        title: NotificationStrings.title,
        leading: HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: list,
          loadingLabel: NotificationStrings.loading,
          errorTitle: NotificationStrings.error,
          onRetry: () => ref.invalidate(notificationsProvider),
          builder: (list) => list.items.isEmpty
              ? const [
                  EmptyState(
                    icon: Icons.notifications_none,
                    title: NotificationStrings.emptyTitle,
                    message: NotificationStrings.emptyMessage,
                  ),
                ]
              : [
                  if (list.unreadCount > 0)
                    AppButton(
                      label: NotificationStrings.markAllRead,
                      icon: Icons.done_all,
                      style: AppButtonStyle.secondary,
                      loading: submitting,
                      onPressed: () => submit(_controller.markAllRead),
                    ),
                  if (formError() case final error?) InfoBanner.error(error),
                  for (final item in list.items)
                    _NotificationCard(item, onTap: () => _open(item)),
                ],
        ),
      ],
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard(this.item, {required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  (IconData, Color fill, Color ink) _look(AppColors c) => switch (item.type) {
    _ when item.data.needsConfirmation => (
      Icons.schedule,
      AppColors.pendingContainer,
      AppColors.onPendingContainer,
    ),
    NotificationType.expenseConfirmed ||
    NotificationType.settlementRecorded => (
      Icons.check_circle_outline,
      AppColors.confirmedContainer,
      AppColors.onConfirmedContainer,
    ),
    NotificationType.expenseDisputed || NotificationType.expenseDeleted => (
      Icons.error_outline,
      AppColors.disputedContainer,
      AppColors.onDisputedContainer,
    ),
    NotificationType.memberAdded || NotificationType.memberJoined => (
      Icons.person_add_outlined,
      c.surfaceHigh,
      c.onSurface,
    ),
    NotificationType.expenseCommented => (
      Icons.chat_bubble_outline,
      c.surfaceHigh,
      c.onSurface,
    ),
    NotificationType.memberPromoted => (
      Icons.manage_accounts_outlined,
      c.surfaceHigh,
      c.onSurface,
    ),
    NotificationType.memberLeft || NotificationType.memberRemoved => (
      Icons.person_remove_outlined,
      c.surfaceHigh,
      c.onSurface,
    ),
    NotificationType.settlementCancelled => (
      Icons.undo,
      c.surfaceHigh,
      c.onSurface,
    ),
    NotificationType.tripArchived => (
      Icons.archive_outlined,
      c.surfaceHigh,
      c.onSurface,
    ),
    _ => (Icons.receipt_long_outlined, c.surfaceHigh, c.onSurface),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final (icon, fill, ink) = _look(c);
    return MergeSemantics(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpace.md),
        borderColor: item.isUnread ? c.secondary : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            Container(
              width: AppSize.thumbnail,
              height: AppSize.thumbnail,
              decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
              child: Icon(icon, size: AppSize.iconMd, color: ink),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xs,
                children: [
                  Text(
                    NotificationStrings.titleOf(item),
                    style: AppText.labelLg,
                  ),
                  Text(
                    NotificationStrings.messageOf(item),
                    style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
                  ),
                  Text(
                    '${item.tripName} · '
                    '${AppDates.ago(item.createdAt, ref.watch(clockProvider)())}',
                    style: AppText.monoSm,
                  ),
                  if (item.isUnread && context.isLargeText) _newBadge,
                ],
              ),
            ),
            if (item.isUnread && !context.isLargeText) _newBadge,
          ],
        ),
      ),
    );
  }

  static const _newBadge = StatusBadge(
    StatusKind.recorded,
    text: NotificationStrings.unread,
  );
}
