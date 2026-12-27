import '../../../dev/fake_store.dart';
import '../../auth/data/models/user.dart';
import 'profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this._store);

  final FakeStore _store;

  FakeAccount get _me => _store.accounts[_store.me]!;

  @override
  Future<User> me() => _store.run(() => _me.user);

  @override
  Future<User> update({String? name, bool? pushEnabled, bool? askLocation}) =>
      _store.run(() {
        if (name != null && name.trim().isEmpty) {
          throw FakeStore.invalid('name', 'Enter your name.');
        }
        final old = _me.user.preferences;
        return _me.user = _me.user.copyWith(
          name: name?.trim(),
          preferences: Preferences(
            pushEnabled: pushEnabled ?? old.pushEnabled,
            askLocation: askLocation ?? old.askLocation,
            currency: old.currency,
          ),
        );
      });

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _store.run(() {
    if (_me.password != currentPassword) {
      throw FakeStore.invalid(
        'currentPassword',
        'Your current password is not right.',
      );
    }
    if (newPassword.length < 8) {
      throw FakeStore.invalid('newPassword', 'Use at least 8 characters.');
    }
    _me.password = newPassword;
  });
}
