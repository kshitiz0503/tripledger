import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/status_badge.dart';
import '../data/models/expense.dart';

/// Words and icons for the API's fixed values.
extension ExpenseStatusLabel on ExpenseStatus {
  StatusKind get kind => switch (this) {
    ExpenseStatus.pending => StatusKind.pending,
    ExpenseStatus.confirmed => StatusKind.confirmed,
    ExpenseStatus.disputed => StatusKind.disputed,
    ExpenseStatus.recorded => StatusKind.recorded,
  };
}

extension ExpenseCategoryLabel on ExpenseCategory {
  String get label => switch (this) {
    ExpenseCategory.food => 'Food and drinks',
    ExpenseCategory.stay => 'Stay',
    ExpenseCategory.travel => 'Travel',
    ExpenseCategory.activities => 'Activities',
    ExpenseCategory.other => 'Other',
  };

  IconData get icon => switch (this) {
    ExpenseCategory.food => Icons.restaurant_outlined,
    ExpenseCategory.stay => Icons.hotel_outlined,
    ExpenseCategory.travel => Icons.directions_car_outlined,
    ExpenseCategory.activities => Icons.hiking_outlined,
    ExpenseCategory.other => Icons.category_outlined,
  };
}

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.upi => 'UPI',
    PaymentMethod.cash => 'Cash',
    PaymentMethod.card => 'Card',
  };
}
