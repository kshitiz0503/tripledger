import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'app_card.dart';
import 'money_text.dart';
import 'photo_thumbnail.dart';
import 'status_badge.dart';

class ExpenseRow extends StatelessWidget {
  const ExpenseRow({
    required this.title,
    required this.time,
    required this.paidBy,
    required this.addedBy,
    required this.paise,
    required this.status,
    this.icon = Icons.receipt_long_outlined,
    this.image,
    this.isEdited = false,
    this.isDeleted = false,
    this.onTap,
    super.key,
  });

  final String title;
  final String time;
  final String paidBy;
  final String addedBy;
  final int paise;
  final StatusKind status;

  /// Category icon, used when there is no photo to show.
  final IconData icon;
  final ImageProvider? image;
  final bool isEdited;
  final bool isDeleted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final stacked = context.isLargeText;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.titleMd),
        Text(
          '$time · Paid by $paidBy · Added by $addedBy',
          style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
        ),
      ],
    );
    final amount = Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      spacing: AppSpace.xs,
      children: [
        MoneyText(paise),
        StatusBadge(status),
        if (isEdited) const StatusBadge(StatusKind.edited),
        if (isDeleted) const StatusBadge(StatusKind.deleted),
      ],
    );

    return MergeSemantics(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpace.md),
        borderColor: status == StatusKind.disputed
            ? AppColors.disputed.withValues(alpha: 0.5)
            : null,
        child: Row(
          spacing: AppSpace.md,
          children: [
            PhotoThumbnail(
              label: image == null ? '' : 'Proof photo',
              image: image,
              fallbackIcon: icon,
            ),
            Expanded(
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.sm,
                      children: [details, amount],
                    )
                  : details,
            ),
            if (!stacked) amount,
          ],
        ),
      ),
    );
  }
}
