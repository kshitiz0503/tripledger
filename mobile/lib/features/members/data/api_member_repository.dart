import '../../../core/models/person_ref.dart';
import '../../../core/network/api_client.dart';
import '../../trips/data/models/trip.dart';
import 'member_repository.dart';
import 'models/invite.dart';
import 'models/member.dart';

class ApiMemberRepository implements MemberRepository {
  ApiMemberRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Member>> list(String tripId) =>
      _api.getList('/trips/$tripId/members', Member.fromJson);

  @override
  Future<List<PersonRef>> contacts({String? excludeTripId}) => _api.getList(
    '/users/me/contacts',
    PersonRef.fromJson,
    query: {'excludeTripId': ?excludeTripId},
  );

  @override
  Future<Member> add(String tripId, String userId) async => Member.fromJson(
    await _api.post('/trips/$tripId/members', body: {'userId': userId}),
  );

  @override
  Future<Member> changeRole(
    String tripId,
    String userId,
    MemberRole role,
  ) async => Member.fromJson(
    await _api.patch(
      '/trips/$tripId/members/$userId',
      body: {'role': role.name},
    ),
  );

  @override
  Future<void> remove(String tripId, String userId) =>
      _api.delete('/trips/$tripId/members/$userId');

  @override
  Future<Invite> createInvite(String tripId) async => Invite.fromJson(
    await _api.post('/trips/$tripId/invites', body: const <String, Object>{}),
  );

  @override
  Future<List<Invite>> invites(String tripId) =>
      _api.getList('/trips/$tripId/invites', Invite.fromJson);

  @override
  Future<void> revokeInvite(String tripId, String inviteId) =>
      _api.delete('/trips/$tripId/invites/$inviteId');

  @override
  Future<InvitePreview> previewInvite(String code) async =>
      InvitePreview.fromJson(
        await _api.getObject('/invites/${Uri.encodeComponent(code)}'),
      );

  @override
  Future<TripDetail> acceptInvite(String code) async => TripDetail.fromJson(
    await _api.post('/invites/${Uri.encodeComponent(code)}/accept'),
  );
}
