import '../../../core/network/api_client.dart';
import 'auth_repository.dart';
import 'models/user.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Stream<void> get sessionEnded => _api.sessions.ended;

  Future<AuthSession> _start(String path, Map<String, Object?> body) async {
    final session = AuthSession.fromJson(
      await _api.post(path, body: body, signedIn: false),
    );
    await _api.sessions.save(session);
    return session;
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) => _start('/auth/register', {
    'name': name,
    'password': password,
    'email': ?email,
    'phone': ?phone,
  });

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) => _start('/auth/login', {'identifier': identifier, 'password': password});

  @override
  Future<void> requestLoginCode(String identifier) => _api.post(
    '/auth/otp/request',
    body: {'identifier': identifier},
    signedIn: false,
  );

  @override
  Future<AuthSession> loginWithCode({
    required String identifier,
    required String code,
  }) => _start('/auth/otp/verify', {'identifier': identifier, 'code': code});

  @override
  Future<void> logout(String refreshToken) async {
    // The stored token can be newer than the one the screen knows.
    final token = _api.sessions.current?.refreshToken ?? refreshToken;
    try {
      await _api.post('/auth/logout', body: {'refreshToken': token});
    } finally {
      await _api.sessions.clear();
    }
  }

  @override
  Future<void> forgotPassword(String identifier) => _api.post(
    '/auth/forgot-password',
    body: {'identifier': identifier},
    signedIn: false,
  );

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _api.post(
    '/auth/reset-password',
    body: {'token': token, 'newPassword': newPassword},
    signedIn: false,
  );
}
