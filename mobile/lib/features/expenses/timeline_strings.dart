/// Wording of the timeline, details, dispute and history screens.
abstract final class TimelineStrings {
  static const title = 'Expense timeline';
  static const tab = 'Expenses';
  static const search = 'Search';
  static const searchHint = 'Search by name or place';
  static const clearSearch = 'Clear search';
  static const filters = 'Filters';
  static String filtersOn(int count) => 'Filters, $count on';
  static String all(int count) => 'All ($count)';
  static const loading = 'Loading expenses';
  static const error = 'Could not load the expenses';
  static const emptyTitle = 'No expenses recorded yet';
  static const emptyMessage =
      'Add your first bill with a photo to start tracking shared costs.';
  static const addFirst = 'Add first expense';
  static const noMatchTitle = 'Nothing matches';
  static const noMatchMessage = 'Try another search, or clear the filters.';
  static const clearFilters = 'Clear filters';
  static const showMore = 'Show more';
  static const applyFilters = 'Show results';
  static const paidBy = 'Paid by';
  static const addedBy = 'Added by';
  static const category = 'Category';
  static const paymentMethod = 'Paid with';
  static const from = 'From';
  static const to = 'To';
  static const anyDate = 'Any date';
  static const editedOnly = 'Only edited expenses';
  static const includeDeleted = 'Show deleted expenses too';

  static const details = 'Expense details';
  static const detailsLoading = 'Loading the expense';
  static const detailsError = 'Could not load this expense';
  static const youNeedToConfirm =
      'This was recorded as paid by you. Is it right?';
  static String waitingFor(String name) => 'Waiting for $name to confirm.';
  static const deletedNote =
      'This expense was deleted. It no longer counts, but its record is kept.';
  static const disputedNote =
      'It still counts in the balances until it is edited, confirmed or '
      'deleted.';
  static String proof(int count) => 'Payment proof ($count)';
  static const openPhoto = 'Open photo';
  static String photo(int number) => 'Proof photo $number';
  static const camera = 'Camera';
  static const gallery = 'Gallery';
  static const noPlace = 'No place saved';
  static const typedPlace = 'typed by hand';
  static const recordedAt = 'Recorded';
  static const context =
      'Photo, place and time support the record. They are not a guarantee.';
  static const osmCredit = 'Address © OpenStreetMap contributors';
  static String equalSplit(int count) => 'Equal split ($count people)';
  static String amountSplit(int count) => 'Split by amount ($count people)';
  static String percentSplit(int count) => 'Split by percent ($count people)';
  static String payer(String name) => '$name (Paid)';
  static const history = 'Change history';
  static String changes(int count) => count == 1 ? '1 entry' : '$count entries';
  static const comments = 'Comments';
  static const noComments = 'No comments yet.';
  static const addComment = 'Add a comment';
  static const send = 'Send comment';
  static const confirm = 'Confirm payment';
  static const confirmed = 'Payment confirmed.';
  static const dispute = 'Dispute expense';
  static const viewDispute = 'View dispute';
  static const edit = 'Edit expense';
  static const delete = 'Delete expense';
  static const deleteTitle = 'Delete this expense?';
  static const deleteMessage =
      'It leaves the totals and balances. The record and its history stay.';
  static const deleteReason = 'Why are you deleting it?';
  static const deleted = 'Expense deleted.';

  static const editTitle = 'Edit expense';
  static const editReason = 'Reason for the change';
  static const editReasonNote =
      'The amount or payer changed, so the group will see why.';
  static const editReasonMissing = 'Say why the amount or payer changed.';
  static const saveEdit = 'Save changes';
  static const edited = 'Changes saved.';
  static const nothingChanged = 'Nothing has changed yet.';
  static const notAllowed = 'You cannot edit this expense';
  static const notAllowedMessage =
      'Only the person who added it, the payer or an admin can.';
  static const conflictTitle = 'Someone else changed this expense';
  static const reload = 'Load the latest version';

  static const disputeTitle = 'Dispute expense';
  static const disputeOpen = 'Open dispute';
  static const disputeReason = 'What is wrong?';
  static const wrongAmount = 'The amount is wrong';
  static const notPayer = 'I did not pay this';
  static const duplicate = 'It was entered twice';
  static const other = 'Something else';
  static const disputeNote = 'Details';
  static const disputeNoteOptional = 'Details (optional)';
  static const disputeNoteMissing = 'Say what is wrong.';
  static const sendDispute = 'Send dispute';
  static const disputeSent = 'Dispute sent.';
  static String flaggedBy(String name, String time) =>
      'Raised by $name · $time';
  static const resolve = 'How to resolve it';
  static const resolveMessage =
      'Correct the expense, or the payer confirms that it is right.';

  static const historyTitle = 'Change history';
  static const historyLoading = 'Loading the history';
  static const historyError = 'Could not load the history';
  static const historyNote = 'Entries cannot be edited or removed.';
  static String log(int count) => 'Changes ($count)';
  static const created = 'added this expense';
  static const didEdit = 'edited this expense';
  static const didConfirm = 'confirmed this payment';
  static const didDispute = 'disputed this expense';
  static const didComment = 'commented';
  static const didDelete = 'deleted this expense';
  static String reason(String text) => 'Reason: $text';
  static const badgeCreated = 'Added';
  static const badgeComment = 'Comment';
}
