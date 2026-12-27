import '../../../dev/fake_store.dart';
import '../logic/group_places.dart';
import 'map_repository.dart';
import 'models/trip_map.dart';

class FakeMapRepository implements MapRepository {
  FakeMapRepository(this._store);

  final FakeStore _store;

  @override
  Future<TripMap> places(String tripId) => _store.run(() {
    _store.access(tripId);
    return groupPlaces(_store.expensesOf(tripId));
  });
}
