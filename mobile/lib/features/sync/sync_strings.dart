abstract final class SyncStrings {
  static const title = 'Offline queue';
  static const subtitle = 'Expenses waiting to be sent';
  static const syncNow = 'Send now';
  static const emptyTitle = 'Nothing is waiting';
  static const emptyMessage =
      'Expenses you save while offline are listed here until they are sent.';
  static const memoryTitle = 'Keep the app open';
  static const memoryNote =
      'This queue is lost if the app is closed. Send it as soon as you are '
      'connected.';
  static const savedNote =
      'These are saved on this phone. They are sent when you open the app or '
      'press Send now while connected.';
  static const safeTitle = 'Nothing is added twice';
  static const safeNote =
      'Each expense has its own number, so sending it again is safe.';
  static String waitingCount(int count) =>
      count == 1 ? '1 waiting' : '$count waiting';
  static const waiting = 'Waiting for a connection';
  static String sending(int sent, int total) =>
      'Sending photo ${sent < total ? sent + 1 : total} of $total';
  static const sendingEdit = 'Sending';
  static const failed = 'Could not send';
  static const refused = 'The server did not accept this';
  static const conflict = 'Someone else changed this expense';
  static const mine = 'My version';
  static const theirs = 'On the server';
  static const keepMine = 'Use mine';
  static const useTheirs = 'Keep the server version';
  static const alreadySaved =
      'Already saved by an earlier try. It was not added again.';
  static String done(String time) => 'Sent · $time';
  static const retry = 'Try again';
  static const remove = 'Remove';
  static const removeTitle = 'Remove this from the queue?';
  static const removeMessage = 'It has not been sent, so it will be lost.';
  static const clearFinished = 'Clear sent items';
  static const newExpense = 'New expense';
  static const edit = 'Edit';
  static String photos(int count) => count == 1 ? '1 photo' : '$count photos';
}
