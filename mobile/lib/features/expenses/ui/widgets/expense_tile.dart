import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../shared/image_from_url.dart';
import '../../../../shared/widgets/expense_row.dart';
import '../../data/models/expense.dart';
import '../../logic/photo_providers.dart';
import '../expense_labels.dart';

/// An expense in a list, with its photo. Opens the details.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile(this.expense, {this.showDate = false, super.key});

  final Expense expense;

  /// Lists that are not grouped by day show the date too.
  final bool showDate;

  static const _thumbnailPixels = 160;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = expense.attachments.firstOrNull;
    final link = photo == null
        ? null
        : ref.watch(photoLinkProvider(photo.id)).value;
    return ExpenseRow(
      title: expense.description,
      time: showDate
          ? AppDates.dayTime(expense.recordedAt)
          : AppDates.time(expense.recordedAt),
      paidBy: expense.paidBy.name,
      addedBy: expense.addedBy.name,
      paise: expense.amount,
      status: expense.status.kind,
      isEdited: expense.isEdited,
      isDeleted: expense.isDeleted,
      icon: expense.category.icon,
      image: link == null
          ? null
          : imageFromUrl(link.url, cacheWidth: _thumbnailPixels),
      onTap: () => context.push(AppRoutes.expense(expense.id)),
    );
  }
}
