import '../../../core/errors/app_exception.dart';
import '../../../dev/fake_store.dart';
import 'auth_repository.dart';
import 'models/user.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this._store);

  final FakeStore _store;

  @override
  Stream<void> get sessionEnded => const Stream.empty();

  static const _wrongLogin = AppException(
    ErrorCode.unauthenticated,
    'The email, phone or password is not right.',
  );

  FakeAccount? _find(String identifier) {
    final wanted = _normal(identifier);
    return _store.accounts.values
        .where((a) => a.user.email == wanted || a.user.phone == wanted)
        .firstOrNull;
  }

  String _normal(String identifier) => identifier.contains('@')
      ? identifier.trim().toLowerCase()
      : identifier.replaceAll(RegExp(r'[\s-]'), '');

  AuthSession _session(User user) {
    _store.currentUserId = user.id;
    return AuthSession(
      user: user,
      accessToken: 'fake-access-${_store.newId()}',
      refreshToken: 'fake-refresh-${_store.newId()}',
    );
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) => _store.run(() {
    if ([email, phone].nonNulls.any((value) => _find(value) != null)) {
      throw const AppException(
        ErrorCode.conflict,
        'An account with this email or phone already exists. Sign in instead.',
      );
    }
    _checkPassword(password, 'password');
    final user = User(
      id: _store.newId(),
      name: name.trim(),
      email: email == null ? null : _normal(email),
      phone: phone == null ? null : _normal(phone),
    );
    _store.accounts[user.id] = FakeAccount(user, password);
    return _session(user);
  });

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) => _store.run(() {
    final account = _find(identifier);
    if (account == null || account.password != password) throw _wrongLogin;
    return _session(account.user);
  });

  @override
  Future<void> requestLoginCode(String identifier) => _store.run(() {
    // Succeeds even without a match, so nobody can test which accounts exist.
    final user = _find(identifier)?.user;
    if (user?.email == null) return;
    _store.loginCode = FakeLoginCode(userId: user!.id, sentAt: _store.now());
  });

  @override
  Future<AuthSession> loginWithCode({
    required String identifier,
    required String code,
  }) => _store.run(() {
    final user = _find(identifier)?.user;
    final sent = _store.loginCode;
    if (user == null ||
        sent == null ||
        sent.userId != user.id ||
        _store.now().difference(sent.sentAt) >= const Duration(minutes: 10)) {
      throw _wrongLogin;
    }
    if (code != FakeLoginCode.digits) {
      if (++sent.wrongGuesses >= 5) _store.loginCode = null;
      throw _wrongLogin;
    }
    _store.loginCode = null;
    return _session(user);
  });

  @override
  Future<void> logout(String refreshToken) =>
      _store.run(() => _store.currentUserId = null);

  @override
  Future<void> forgotPassword(String identifier) => _store.run(() {
    // Succeeds even without a match, so nobody can test which accounts exist.
    final account = _find(identifier);
    if (account == null) return;
    _store
      ..resetToken = _store.newId()
      ..resetUserId = account.user.id;
  });

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _store.run(() {
    if (token != _store.resetToken) {
      throw const AppException(
        ErrorCode.unauthenticated,
        'This reset link has expired or was already used. Ask for a new one.',
      );
    }
    _checkPassword(newPassword, 'newPassword');
    _store.accounts[_store.resetUserId]!.password = newPassword;
    _store.resetToken = null;
  });

  void _checkPassword(String password, String field) {
    if (password.length < 8) {
      throw FakeStore.invalid(field, 'Use at least 8 characters.');
    }
  }
}
