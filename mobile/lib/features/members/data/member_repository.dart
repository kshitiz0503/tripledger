import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/person_ref.dart';
import '../../trips/data/models/trip.dart';
import 'models/invite.dart';
import 'models/member.dart';

abstract interface class MemberRepository {
  Future<List<Member>> list(String tripId);

  /// People from my earlier trips who are not in [excludeTripId].
  Future<List<PersonRef>> contacts({String? excludeTripId});
  Future<Member> add(String tripId, String userId);
  Future<Member> changeRole(String tripId, String userId, MemberRole role);

  /// Removes someone, or leaves the trip when [userId] is me.
  Future<void> remove(String tripId, String userId);

  Future<Invite> createInvite(String tripId);
  Future<List<Invite>> invites(String tripId);
  Future<void> revokeInvite(String tripId, String inviteId);
  Future<InvitePreview> previewInvite(String code);
  Future<TripDetail> acceptInvite(String code);
}

/// Set in `app/data_source.dart`.
final memberRepositoryProvider = Provider<MemberRepository>(
  (ref) => throw UnimplementedError(),
);
