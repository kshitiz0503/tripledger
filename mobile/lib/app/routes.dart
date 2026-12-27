/// Every path in the app. Screens use these instead of writing paths.
abstract final class AppRoutes {
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const verifyEmail = '/verify-email';

  static const home = '/home';
  static const expenses = '/expenses';
  static const balances = '/balances';
  static const profile = '/profile';

  static const addExpense = '/add-expense';
  static const createTrip = '/create-trip';
  static const notifications = '/notifications';
  static const syncQueue = '/sync';
  static const changePassword = '/account/password';
  static const privacy = '/account/privacy';
  static const gallery = '/gallery';

  static String join(String code) => '/join/$code';
  static String trip(String tripId) => '/home/trips/$tripId';
  static String tripSettings(String tripId) => '/trips/$tripId/settings';
  static String tripMembers(String tripId) => '/trips/$tripId/members';
  static String tripInvite(String tripId) => '/trips/$tripId/invite';
  static String tripReports(String tripId) => '/trips/$tripId/reports';
  static String tripMap(String tripId, {String? expenseId}) =>
      '/trips/$tripId/map${expenseId == null ? '' : '?expense=$expenseId'}';
  static String repayments(String tripId) => '/trips/$tripId/repayments';

  static String settleUp(
    String tripId, {
    required String from,
    required String to,
    required int amount,
  }) => Uri(
    path: '/trips/$tripId/settle',
    queryParameters: {'from': from, 'to': to, 'amount': '$amount'},
  ).toString();

  static String expense(String id) => '/expense/$id';
  static String editExpense(String id) => '/expense/$id/edit';
  static String expenseHistory(String id) => '/expense/$id/history';
  static String disputeExpense(String id) => '/expense/$id/dispute';
}
