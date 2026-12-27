import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/confirm_sheet.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_state.dart';
import '../../shared/widgets/expense_row.dart';
import '../../shared/widgets/loading_state.dart';
import '../../shared/widgets/member_avatar.dart';
import '../../shared/widgets/money_text.dart';
import '../../shared/widgets/photo_thumbnail.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/status_badge.dart';
import 'gallery_preview.dart';

class SharedWidgetsPage extends StatelessWidget {
  const SharedWidgetsPage({super.key});

  @override
  Widget build(BuildContext context) => GalleryPreview(
    title: 'Shared widgets',
    builder: (context) => [
      _type(context),
      _money(),
      _badges(),
      _rows(),
      _avatars(),
      _buttons(context),
      _fields(),
      _headers(),
      const GallerySection(
        title: 'Loading, empty and error',
        children: [LoadingState(label: 'Loading expenses', rows: 2)],
      ),
      EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No expenses recorded yet',
        message: 'Add your first receipt to start tracking shared costs.',
        actionLabel: 'Add first expense',
        onAction: () {},
      ),
      ErrorState(
        title: 'Could not load expenses',
        message: 'Check your connection and try again.',
        onRetry: () {},
      ),
    ],
  );

  Widget _type(BuildContext context) => const GallerySection(
    title: 'Fonts and weights',
    children: [
      Text('Afacad Flux 700 ₹9,800', style: AppText.display),
      Text('Afacad Flux 600 ₹9,800', style: AppText.headlineMd),
      Text('Instrument Sans 600 ₹9,800', style: AppText.titleLg),
      Text('Instrument Sans 400 ₹9,800', style: AppText.bodyLg),
      Text('Spline Sans Mono 500 ₹9,800', style: AppText.monoMd),
    ],
  );

  Widget _money() => const GallerySection(
    title: 'Money',
    children: [
      Wrap(
        spacing: AppSpace.lg,
        runSpacing: AppSpace.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          MoneyText(10000000, style: AppText.headlineLg),
          MoneyText.net(304000),
          MoneyText.net(-86000),
          MoneyText.net(0),
          MoneyText(1250),
        ],
      ),
    ],
  );

  Widget _badges() => GallerySection(
    title: 'Status badges',
    children: [
      Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final kind in StatusKind.values) StatusBadge(kind),
          for (final kind in StatusKind.values)
            StatusBadge(kind, showIcon: true),
        ],
      ),
    ],
  );

  Widget _rows() => GallerySection(
    title: 'Expense rows',
    children: [
      ExpenseRow(
        title: 'Hotel booking',
        time: '09:31',
        paidBy: 'Kshitiz',
        addedBy: 'Rahul',
        paise: 500000,
        status: StatusKind.pending,
        icon: Icons.hotel_outlined,
        onTap: () {},
      ),
      ExpenseRow(
        title: 'Dinner',
        time: '20:42',
        paidBy: 'Sagar',
        addedBy: 'Kshitiz',
        paise: 50000,
        status: StatusKind.confirmed,
        icon: Icons.restaurant_outlined,
        isEdited: true,
        onTap: () {},
      ),
      ExpenseRow(
        title: 'Petrol',
        time: '11:15',
        paidBy: 'Rahul',
        addedBy: 'Rahul',
        paise: 120000,
        status: StatusKind.disputed,
        icon: Icons.local_gas_station_outlined,
        onTap: () {},
      ),
    ],
  );

  Widget _avatars() => const GallerySection(
    title: 'Avatars and thumbnails',
    children: [
      Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          MemberAvatar(name: 'Kshitiz', isMe: true),
          MemberAvatar(name: 'Sagar'),
          MemberAvatar(name: 'Rahul', size: AppSize.avatarSm),
          PhotoThumbnail(label: 'No photo'),
          PhotoThumbnail(
            label: 'Stay expense',
            fallbackIcon: Icons.hotel_outlined,
          ),
        ],
      ),
    ],
  );

  Widget _buttons(BuildContext context) => GallerySection(
    title: 'Buttons and confirm sheet',
    children: [
      AppButton(
        label: 'Open confirm sheet',
        onPressed: () => showConfirmSheet(
          context,
          title: 'Archive this trip?',
          message: 'It moves to your archive. Nothing is erased.',
          confirmLabel: 'Archive trip',
        ),
      ),
      AppButton(
        label: 'Open sheet with a reason',
        style: AppButtonStyle.secondary,
        onPressed: () => showConfirmSheet(
          context,
          title: 'Delete this expense?',
          message: 'It leaves the totals, but its history is kept.',
          confirmLabel: 'Delete expense',
          reasonLabel: 'Reason',
          destructive: true,
        ),
      ),
      AppButton(
        label: 'Confirm payment',
        icon: Icons.check,
        style: AppButtonStyle.success,
        onPressed: () {},
      ),
      AppButton(
        label: 'Dispute expense',
        style: AppButtonStyle.danger,
        onPressed: () {},
      ),
      AppButton(label: 'Saving', loading: true, onPressed: () {}),
      const AppButton(label: 'Disabled', onPressed: null),
      AppButton(
        label: 'New trip',
        icon: Icons.add,
        style: AppButtonStyle.text,
        expand: false,
        onPressed: () {},
      ),
    ],
  );

  Widget _fields() => const GallerySection(
    title: 'Fields',
    children: [
      AppCard(
        child: Column(
          spacing: AppSpace.md,
          children: [
            AppTextField.amount(label: 'Amount (INR)'),
            AppTextField(
              label: 'Email or phone',
              hint: 'name@example.com',
              icon: Icons.mail_outline,
            ),
            AppTextField(
              label: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
            ),
            AppTextField(
              label: 'Description',
              errorText: 'Enter a description.',
            ),
          ],
        ),
      ),
    ],
  );

  Widget _headers() => GallerySection(
    title: 'Headers',
    children: [
      Builder(
        builder: (context) => ColoredBox(
          color: context.colors.surface,
          child: ScreenHeader(
            eyebrow: 'Manali Trip 2026',
            title: 'Expense timeline',
            actions: [
              AppIconButton(
                icon: Icons.notifications_outlined,
                label: 'Notifications',
                badgeCount: 3,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
