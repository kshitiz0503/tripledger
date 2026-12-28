import '../../../core/network/api_client.dart';
import '../../expenses/data/models/expense.dart';
import 'models/trip.dart';
import 'trip_repository.dart';

class ApiTripRepository implements TripRepository {
  ApiTripRepository(this._api, {required this.now});

  final ApiClient _api;
  final DateTime Function() now;

  @override
  Future<TripDetail> create(TripInput input) async =>
      TripDetail.fromJson(await _api.post('/trips', body: input.toJson()));

  @override
  Future<List<TripSummary>> list({TripStatus? status}) => _api.getList(
    '/trips',
    (json) => TripSummary.fromJson(_steady(json)),
    query: {'status': ?status?.name},
  );

  @override
  Future<TripDetail> detail(String tripId) async =>
      TripDetail.fromJson(_steady(await _api.getObject('/trips/$tripId')));

  @override
  Future<TripDetail> update(String tripId, TripInput input) async =>
      TripDetail.fromJson(
        await _api.patch('/trips/$tripId', body: input.toJson()),
      );

  /// Every answer has a new link for the same photo. Keeping the first one until
  /// it is about to end means the photo is not downloaded again each time.
  final _covers = <String, Json>{};
  static const _margin = Duration(minutes: 2);

  Json _steady(Json trip) {
    final cover = trip['cover'] as Json?;
    if (cover == null) return trip;
    final known = _covers[cover['id']];
    final ends = DateTime.tryParse('${known?['expiresAt']}');
    if (ends == null || ends.isBefore(now().add(_margin))) {
      _covers['${cover['id']}'] = cover;
      return trip;
    }
    return {...trip, 'cover': known};
  }

  @override
  Future<void> setCover(String tripId, String? attachmentId) =>
      _api.patch('/trips/$tripId', body: {'coverAttachmentId': attachmentId});

  @override
  Future<void> archive(String tripId) => _api.delete('/trips/$tripId');

  @override
  Future<void> setMuted(String tripId, {required bool muted}) =>
      _api.patch('/trips/$tripId/notifications', body: {'muted': muted});

  @override
  Future<List<Expense>> activity() =>
      _api.getList('/users/me/activity', Expense.fromJson);
}
