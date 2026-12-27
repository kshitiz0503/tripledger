import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../../../core/models/person_ref.dart';
import '../../auth/logic/session_controller.dart';
import '../../trips/data/models/trip.dart';
import '../../trips/logic/trip_providers.dart';
import '../data/member_repository.dart';
import '../data/models/invite.dart';
import '../data/models/member.dart';

/// Active invite links. Only admins may ask for these.
final invitesProvider = FutureProvider.autoDispose.family<List<Invite>, String>(
  (ref, tripId) {
    ref.watch(dataVersionProvider);
    return ref.watch(memberRepositoryProvider).invites(tripId);
  },
);

/// People from earlier trips. The argument is a trip to leave out.
final contactsProvider = FutureProvider.autoDispose
    .family<List<PersonRef>, String?>((ref, excludeTripId) {
      ref
        ..watch(dataVersionProvider)
        ..watch(myIdProvider);
      return ref
          .watch(memberRepositoryProvider)
          .contacts(excludeTripId: excludeTripId);
    });

final invitePreviewProvider = FutureProvider.autoDispose
    .family<InvitePreview, String>(
      (ref, code) => ref.watch(memberRepositoryProvider).previewInvite(code),
    );

/// Everything that changes who is in a trip.
class MemberActions {
  MemberActions(this._ref);

  final Ref _ref;

  MemberRepository get _members => _ref.read(memberRepositoryProvider);
  void _changed() => _ref.read(dataVersionProvider.notifier).changed();

  Future<void> add(String tripId, String userId) async {
    await _members.add(tripId, userId);
    _changed();
  }

  Future<void> changeRole(String tripId, String userId, MemberRole role) async {
    await _members.changeRole(tripId, userId, role);
    _changed();
  }

  Future<void> remove(String tripId, String userId) async {
    await _members.remove(tripId, userId);
    _changed();
  }

  Future<void> leave(String tripId) async {
    await _members.remove(tripId, _ref.read(myIdProvider));
    _ref.read(currentTripProvider.notifier).clear();
    _changed();
  }

  Future<void> createInvite(String tripId) async {
    await _members.createInvite(tripId);
    _changed();
  }

  Future<void> revokeInvite(String tripId, String inviteId) async {
    await _members.revokeInvite(tripId, inviteId);
    _changed();
  }

  Future<TripDetail> join(String code) async {
    final trip = await _members.acceptInvite(code);
    _changed();
    return trip;
  }
}

final memberActionsProvider = Provider<MemberActions>(MemberActions.new);

/// Reads the code from a pasted link such as `https://.../join/abc`, or from a
/// code on its own. Null if it is neither.
String? inviteCodeFrom(String text) {
  final match = RegExp(r'^(?:\S*/join/)?([A-Za-z0-9_-]{6,40})/?$')
      .firstMatch(text.trim());
  return match?[1];
}
