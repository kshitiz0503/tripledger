import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/data/models/user.dart';

/// Where the session is written on this phone.
abstract interface class SecureValue {
  Future<String?> read();
  Future<void> write(String? value);
}

/// The iOS Keychain, or encrypted storage on Android.
class KeychainValue implements SecureValue {
  const KeychainValue(this._key);

  final String _key;

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      // Unreadable, such as after restoring a backup: sign in again.
      return null;
    }
  }

  @override
  Future<void> write(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);
}

/// The logged-in session: in memory, and kept safely between app starts.
class SessionStore {
  SessionStore(this._saved);

  final SecureValue _saved;
  final _ended = StreamController<void>.broadcast();

  AuthSession? current;

  /// The server ended the session, so the user must sign in again.
  Stream<void> get ended => _ended.stream;

  Future<AuthSession?> restore() async {
    final text = await _saved.read();
    if (text == null) return null;
    try {
      return current = AuthSession.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      );
    } on Object {
      // Written by an older version of the app.
      await _saved.write(null);
      return null;
    }
  }

  Future<void> save(AuthSession session) {
    current = session;
    return _saved.write(jsonEncode(session));
  }

  Future<void> saveUser(User user) async {
    final session = current;
    if (session == null) return;
    await save(
      AuthSession(
        user: user,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      ),
    );
  }

  Future<void> clear() {
    current = null;
    return _saved.write(null);
  }

  Future<void> end() async {
    await clear();
    _ended.add(null);
  }
}
