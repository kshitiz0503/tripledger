import '../../expenses/data/models/attachment.dart';
import '../../expenses/data/models/expense.dart';
import '../../expenses/data/models/expense_input.dart';
import '../../expenses/logic/expense_actions.dart';

enum QueueStatus {
  waiting,
  sending,

  /// Can be tried again as it is.
  failed,

  /// The server refused it. Sending it again will not help.
  refused,

  /// Someone else changed the expense first.
  conflict,

  /// An earlier try had worked, so nothing was added twice.
  alreadySaved,
  done,
}

/// A new expense, or an edit, waiting to be sent.
class QueueItem {
  const QueueItem({
    required this.id,
    required this.tripId,
    required this.title,
    required this.amount,
    required this.photos,
    required this.uploaded,
    this.input,
    this.edit,
    this.expenseId,
    this.status = QueueStatus.waiting,
    this.message,
    this.tries = 0,
    this.photosSent = 0,
    this.latest,
    this.finishedAt,
  });

  /// The expense's `clientId`, or the edited expense's id.
  final String id;
  final String tripId;
  final String title;
  final int amount;
  final List<LocalPhoto> photos;
  final UploadedPhotos uploaded;

  /// Set for a new expense.
  final ExpenseInput? input;

  /// Set for an edit.
  final ExpenseEdit? edit;
  final String? expenseId;

  final QueueStatus status;
  final String? message;
  final int tries;
  final int photosSent;

  /// In a conflict: the expense as it is on the server now.
  final Expense? latest;
  final DateTime? finishedAt;

  bool get isEdit => edit != null;
  bool get isFinished =>
      status == QueueStatus.done || status == QueueStatus.alreadySaved;

  QueueItem withPhotos(List<LocalPhoto> photos, UploadedPhotos uploaded) =>
      _copy(photos: photos, uploaded: uploaded, message: message);

  QueueItem copyWith({
    QueueStatus? status,
    String? message,
    int? tries,
    int? photosSent,
    Expense? latest,
    ExpenseEdit? edit,
    DateTime? finishedAt,
  }) => _copy(
    status: status,
    message: message,
    tries: tries,
    photosSent: photosSent,
    latest: latest,
    edit: edit,
    finishedAt: finishedAt,
  );

  QueueItem _copy({
    QueueStatus? status,
    String? message,
    int? tries,
    int? photosSent,
    Expense? latest,
    ExpenseEdit? edit,
    DateTime? finishedAt,
    List<LocalPhoto>? photos,
    UploadedPhotos? uploaded,
  }) => QueueItem(
    id: id,
    tripId: tripId,
    title: title,
    amount: amount,
    photos: photos ?? this.photos,
    uploaded: uploaded ?? this.uploaded,
    input: input,
    edit: edit ?? this.edit,
    expenseId: expenseId,
    status: status ?? this.status,
    message: message,
    tries: tries ?? this.tries,
    photosSent: photosSent ?? this.photosSent,
    latest: latest ?? this.latest,
    finishedAt: finishedAt ?? this.finishedAt,
  );
}
