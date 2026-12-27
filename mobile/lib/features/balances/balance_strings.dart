abstract final class BalanceStrings {
  static const tab = 'Balances';
  static const title = 'Member balances';
  static const loading = 'Loading balances';
  static const error = 'Could not load the balances';
  static const whoOwes = 'Who owes whom';
  static String owes(String from, String to) => '$from owes $to';
  static const suggestion = 'Suggested repayment';
  static String settle(String amount) => 'Settle $amount';
  static const remind = 'Send reminder';
  static const notConnected = 'This is not connected to a server yet.';
  static const net = 'Net position per member';
  static String you(String name) => '$name (You)';
  static const netNote =
      'Plus means the person gets money back. Minus means they owe.';
  static const settledTitle = 'Everyone is settled';
  static const settledMessage = 'Nobody owes anything in this trip.';
  static const emptyTitle = 'Nothing to settle yet';
  static const emptyMessage = 'Balances appear once an expense is added.';
  static String disputed(int count) => count == 1
      ? '1 disputed expense is included until it is resolved.'
      : '$count disputed expenses are included until they are resolved.';

  static const history = 'Repayment history';
  static const historyLoading = 'Loading repayments';
  static const historyError = 'Could not load the repayments';
  static const historyEmptyTitle = 'No repayments yet';
  static const historyEmptyMessage =
      'Repayments you record from Balances are listed here.';
  static const openBalances = 'Open balances';
  static const recorded = 'Recorded';
  static const cancelled = 'Cancelled';
  static String cancelledFor(String reason) => 'Cancelled: $reason';
  static String recordedBy(String name) => 'Recorded by $name';
  static const cancel = 'Cancel repayment';
  static const cancelTitle = 'Cancel this repayment?';
  static const cancelMessage =
      'Use this if it was recorded by mistake. The balances go back to what '
      'they were, and the entry stays in the list.';
  static const cancelReason = 'Why are you cancelling it?';
  static const cancelDone = 'Repayment cancelled.';
  static const awaiting = 'Waiting for your confirmation';
  static const confirmReceipt = 'Confirm receipt';
  static const disputePayment = 'Dispute payment';

  static const settleTitle = 'Record repayment';
  static String pays(String from, String to) => '$from pays $to';
  static const full = 'Full amount';
  static const partial = 'Part of it';
  static const partialAmount = 'Amount paid (₹)';
  static const partialInvalid = 'Enter an amount above ₹0.';
  static String partialTooMuch(String amount) => 'Enter $amount or less.';
  static const method = 'Paid with';
  static const note = 'Note (optional)';
  static const noteHint = 'UPI reference';
  static const attach = 'Attach transfer receipt';
  static const attachNote = 'Optional screenshot of the payment';
  static const noMoneyMoves =
      'TripLedger does not move money. Record this after you have paid.';
  static String record(String amount) => 'Record $amount repayment';
  static String confirmTitle(String amount) => 'Record $amount?';
  static String confirmMessage(String from, String to) =>
      'This says $from has already paid $to. Both will see it.';
  static const confirm = 'Record repayment';
  static const done = 'Repayment recorded.';
  static const notAllowed = 'You cannot record this repayment';
  static const notAllowedMessage =
      'Only the person paying, the person receiving or an admin can.';
  static const viewHistory = 'View repayment history';
}
