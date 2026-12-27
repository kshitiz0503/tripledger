import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../data/auth_repository.dart';
import '../data/models/user.dart';

/// The session saved on this phone, or null. The gallery and tests set one.
final initialSessionProvider = Provider<AuthSession?>((ref) => null);

/// Who is logged in. Null means nobody.
class SessionController extends Notifier<AuthSession?> {
  @override
  AuthSession? build() {
    final ended = ref
        .watch(authRepositoryProvider)
        .sessionEnded
        .listen((_) => state = null);
    ref.onDispose(ended.cancel);
    return ref.watch(initialSessionProvider);
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> login({
    required String identifier,
    required String password,
  }) async => _start(
    await _repository.login(identifier: identifier, password: password),
  );

  Future<void> requestLoginCode(String identifier) =>
      _repository.requestLoginCode(identifier);

  Future<void> loginWithCode({
    required String identifier,
    required String code,
  }) async => _start(
    await _repository.loginWithCode(identifier: identifier, code: code),
  );

  Future<void> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) async => _start(
    await _repository.register(
      name: name,
      password: password,
      email: email,
      phone: phone,
    ),
  );

  void _start(AuthSession session) {
    ref.read(dataVersionProvider.notifier).changed();
    state = session;
  }

  /// Signs out on this phone even if the server cannot be reached.
  Future<void> logout() async {
    final token = state?.refreshToken;
    try {
      if (token != null) await _repository.logout(token);
    } on Exception catch (_) {
      // The session on the server expires by itself.
    }
    state = null;
  }

  Future<void> forgotPassword(String identifier) =>
      _repository.forgotPassword(identifier);

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _repository.resetPassword(token: token, newPassword: newPassword);

  /// Keeps the name on screen in step with the profile.
  void userChanged(User user) {
    final session = state;
    if (session == null) return;
    state = AuthSession(
      user: user,
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
  }
}

final sessionProvider = NotifierProvider<SessionController, AuthSession?>(
  SessionController.new,
);

/// The logged-in user's id. Empty when nobody is logged in.
final myIdProvider = Provider<String>(
  (ref) => ref.watch(sessionProvider.select((s) => s?.user.id ?? '')),
);
