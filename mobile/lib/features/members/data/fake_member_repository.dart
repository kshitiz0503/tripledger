import '../../../core/errors/app_exception.dart';
import '../../../core/models/person_ref.dart';
import '../../../dev/fake_store.dart';
import '../../notifications/data/models/app_notification.dart';
import '../../trips/data/models/trip.dart';
import 'member_repository.dart';
import 'models/invite.dart';
import 'models/member.dart';

class FakeMemberRepository implements MemberRepository {
  FakeMemberRepository(this._store);

  final FakeStore _store;

  static const _lastAdmin = AppException(
    ErrorCode.conflict,
    'A trip needs at least one admin. Make someone else an admin first.',
  );

  void _replace(String tripId, Member old, {MemberRole? role, bool? left}) {
    final list = _store.members[tripId]!;
    final updated = Member(
      userId: old.userId,
      name: old.name,
      role: role ?? old.role,
      status: left ?? !old.isActive ? MemberStatus.left : MemberStatus.active,
      joinedAt: old.joinedAt,
    );
    list[list.indexOf(old)] = updated;
  }

  Member _active(String tripId, String userId) {
    final member = _store.memberOf(tripId, userId);
    if (member == null || !member.isActive) throw FakeStore.notFound('Member');
    return member;
  }

  void _keepAnAdmin(String tripId, Member member) {
    final admins = _store.members[tripId]!.where(
      (m) => m.isActive && m.isAdmin,
    );
    if (member.isAdmin && admins.length == 1) throw _lastAdmin;
  }

  Member _join(String tripId, String userId) {
    final existing = _store.memberOf(tripId, userId);
    if (existing?.isActive ?? false) {
      throw const AppException(
        ErrorCode.conflict,
        'Already a member of this trip.',
      );
    }
    if (existing != null) {
      _replace(tripId, existing, left: false);
    } else {
      _store.members[tripId]!.add(
        Member(
          userId: userId,
          name: _store.person(userId).name,
          role: MemberRole.member,
          status: MemberStatus.active,
          joinedAt: _store.now().toUtc(),
        ),
      );
    }
    return _active(tripId, userId);
  }

  @override
  Future<List<Member>> list(String tripId) => _store.run(() {
    _store.access(tripId);
    return List.of(_store.members[tripId]!);
  });

  Set<String> get _contactIds => {
    for (final people in _store.members.values)
      if (people.any((m) => m.userId == _store.me))
        for (final member in people)
          if (member.userId != _store.me) member.userId,
  };

  @override
  Future<List<PersonRef>> contacts({String? excludeTripId}) => _store.run(() {
    final already = {
      for (final member in _store.members[excludeTripId] ?? const <Member>[])
        if (member.isActive) member.userId,
    };
    return [for (final id in _contactIds.difference(already)) _store.person(id)]
      ..sort((a, b) => a.name.compareTo(b.name));
  });

  @override
  Future<Member> add(String tripId, String userId) => _store.run(() {
    _store.requireAdmin(tripId);
    if (!_contactIds.contains(userId)) throw FakeStore.notFound('Person');
    final member = _join(tripId, userId);
    _store.notify([userId], NotificationType.memberAdded, tripId: tripId);
    return member;
  });

  @override
  Future<Member> changeRole(String tripId, String userId, MemberRole role) =>
      _store.run(() {
        _store.requireAdmin(tripId);
        final member = _active(tripId, userId);
        if (role == MemberRole.member) _keepAnAdmin(tripId, member);
        _replace(tripId, member, role: role);
        if (role == MemberRole.admin && !member.isAdmin) {
          _store.notify(
            [userId],
            NotificationType.memberPromoted,
            tripId: tripId,
          );
        }
        return _active(tripId, userId);
      });

  @override
  Future<void> remove(String tripId, String userId) => _store.run(() {
    if (userId == _store.me) {
      _store.access(tripId);
    } else {
      _store.requireAdmin(tripId);
    }
    final member = _active(tripId, userId);
    _keepAnAdmin(tripId, member);
    _replace(tripId, member, left: true);
    if (userId == _store.me) {
      _store.notify(
        _store.activeIds(tripId, adminsOnly: true),
        NotificationType.memberLeft,
        tripId: tripId,
      );
    } else {
      _store.notify([userId], NotificationType.memberRemoved, tripId: tripId);
    }
  });

  @override
  Future<Invite> createInvite(String tripId) => _store.run(() {
    _store.requireAdmin(tripId);
    final code = _store.newId().replaceAll('-', '').substring(0, 10);
    return _store.addInvite(tripId, code, createdBy: _store.me).invite;
  });

  bool _usable(FakeInvite invite) =>
      !invite.revoked && invite.invite.expiresAt.isAfter(_store.now());

  @override
  Future<List<Invite>> invites(String tripId) => _store.run(() {
    _store.requireAdmin(tripId);
    return [
      for (final invite in _store.invites.values)
        if (invite.tripId == tripId && _usable(invite)) invite.invite,
    ];
  });

  @override
  Future<void> revokeInvite(String tripId, String inviteId) => _store.run(() {
    _store.requireAdmin(tripId);
    final match = _store.invites.values
        .where((i) => i.invite.id == inviteId && i.tripId == tripId)
        .firstOrNull;
    if (match == null) throw FakeStore.notFound('Invite');
    match.revoked = true;
  });

  FakeInvite _invite(String code) {
    final invite = _store.invites[code] ?? (throw FakeStore.notFound('Invite'));
    if (!_usable(invite)) {
      throw const AppException(
        ErrorCode.inviteExpired,
        'This invite has expired or was cancelled. Ask for a new link.',
      );
    }
    return invite;
  }

  @override
  Future<InvitePreview> previewInvite(String code) => _store.run(() {
    final invite = _invite(code);
    final trip = _store.summary(invite.tripId);
    return InvitePreview(
      tripName: trip.name,
      destination: trip.destination,
      startDate: trip.startDate,
      endDate: trip.endDate,
      invitedBy: _store.person(invite.createdBy).name,
      memberCount: trip.memberCount,
      cover: trip.cover,
    );
  });

  @override
  Future<TripDetail> acceptInvite(String code) => _store.run(() {
    final tripId = _invite(code).tripId;
    _join(tripId, _store.me);
    _store.notify(
      _store.activeIds(tripId, adminsOnly: true),
      NotificationType.memberJoined,
      tripId: tripId,
    );
    return _store.detail(tripId);
  });
}
