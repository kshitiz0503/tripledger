import '../../expenses/data/api_expense_repository.dart';
import '../../expenses/data/models/expense.dart';
import '../../expenses/data/models/expense_query.dart';
import '../logic/group_places.dart';
import 'map_repository.dart';
import 'models/trip_map.dart';

/// Endpoint 47 does not exist yet, so the phone groups the expenses itself.
class ApiMapRepository implements MapRepository {
  ApiMapRepository(this._expenses);

  final ApiExpenseRepository _expenses;

  @override
  Future<TripMap> places(String tripId) async {
    final all = <Expense>[];
    for (var page = 1; ; page++) {
      final result = await _expenses.list(
        tripId,
        const ExpenseQuery(),
        page: page,
        limit: ApiExpenseRepository.maxPage,
      );
      all.addAll(result.items);
      if (!result.hasMore) return groupPlaces(all);
    }
  }
}
