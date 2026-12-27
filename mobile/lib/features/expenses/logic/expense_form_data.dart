import '../../../core/money/money_format.dart';
import '../data/models/attachment.dart';
import '../data/models/expense.dart';
import '../expense_strings.dart';
import 'split_draft.dart';

/// A photo in the form: new on this phone, or already on the server.
class FormPhoto {
  const FormPhoto.local(LocalPhoto this.local) : attachment = null;
  const FormPhoto.saved(AttachmentRef this.attachment) : local = null;

  final LocalPhoto? local;
  final AttachmentRef? attachment;

  PhotoSource get source => local?.source ?? attachment!.source;
}

/// Everything typed or chosen in the add and edit forms.
class ExpenseFormData {
  ExpenseFormData.add({required this.payerId, required List<String> people})
    : split = SplitDraft.everyone(people);

  ExpenseFormData.edit(Expense expense, List<String> people)
    : amountText = formatPaise(expense.amount).substring(1),
      description = expense.description,
      category = expense.category,
      paymentMethod = expense.paymentMethod,
      payerId = expense.paidBy.id,
      split = SplitDraft.fromExpense(expense, people),
      photos = [for (final a in expense.attachments) FormPhoto.saved(a)];

  String amountText = '';
  String description = '';
  ExpenseCategory? category;
  PaymentMethod? paymentMethod;
  String payerId;
  SplitDraft split;
  List<FormPhoto> photos = [];
  Map<String, String> errors = {};

  /// Same limits as the server.
  static const maxPhotos = 10;
  static const _maxAmount = 100000000000;
  static const _maxDescription = 200;

  int? get amount => parseRupees(amountText);

  bool validate() {
    final amount = this.amount;
    errors = {
      if (amount == null || amount <= 0)
        'amount': ExpenseStrings.amountMissing
      else if (amount > _maxAmount)
        'amount': ExpenseStrings.amountTooLarge,
      if (description.trim().isEmpty)
        'description': ExpenseStrings.descriptionMissing
      else if (description.trim().length > _maxDescription)
        'description': ExpenseStrings.descriptionLong,
      if (category == null) 'category': ExpenseStrings.categoryMissing,
      if (paymentMethod == null) 'paymentMethod': ExpenseStrings.paymentMissing,
      if (photos.isEmpty) 'attachmentIds': ExpenseStrings.photoMissing,
      'split': ?split.problem(amount ?? 0),
    };
    return errors.isEmpty;
  }
}
