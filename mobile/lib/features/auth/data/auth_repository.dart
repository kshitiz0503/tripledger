import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/user.dart';

abstract interface class AuthRepository {
  /// Tells the app when the server has ended the session.
  Stream<void> get sessionEnded;

  Future<AuthSession> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  });
  Future<AuthSession> login({
    required String identifier,
    required String password,
  });

  /// Emails a one-time code. Succeeds even when no account matches.
  Future<void> requestLoginCode(String identifier);
  Future<AuthSession> loginWithCode({
    required String identifier,
    required String code,
  });
  Future<void> logout(String refreshToken);
  Future<void> forgotPassword(String identifier);
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });
}

/// Set in `app/data_source.dart`.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError(),
);
