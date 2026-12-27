abstract final class ReportStrings {
  static const title = 'Trip reports';
  static const loading = 'Loading the report';
  static const error = 'Could not load the report';
  static const emptyTitle = 'Nothing to report yet';
  static const emptyMessage =
      'Add an expense to see totals by category and person.';
  static const total = 'Total trip expenses';
  static const expenses = 'Expenses';
  static const perDay = 'Average per trip day';
  static const categories = 'By category';
  static const people = 'By person';
  static String paid(String amount) => 'Paid $amount';
  static String share(String amount) => 'Share $amount';
  static String items(int count) =>
      count == 1 ? '1 expense' : '$count expenses';
  static const export = 'Export';
  static const exportPdf = 'Export PDF';
  static const exportExcel = 'Export Excel';
}
