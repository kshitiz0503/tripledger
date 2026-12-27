import 'dart:async';

import 'package:dio/dio.dart';

import '../../features/auth/data/models/user.dart';
import '../errors/app_exception.dart';
import 'session_store.dart';

typedef Json = Map<String, dynamic>;

/// Talks to the server: adds the access token, renews it when it runs out, and
/// turns every failure into an [AppException]. It never writes to the console.
class ApiClient {
  ApiClient({required String baseUrl, required this.sessions, Dio? dio})
    : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 10)
      ..sendTimeout = const Duration(seconds: 60)
      ..receiveTimeout = const Duration(seconds: 30)
      // Errors are read from the body below.
      ..validateStatus = (_) => true;
  }

  final Dio _dio;
  final SessionStore sessions;
  Future<bool>? _renewing;

  Future<Json> getObject(String path, {Json? query}) async =>
      (await _send('GET', path, query: query))['data'] as Json;

  /// The whole answer, for lists with `meta`.
  Future<Json> getPage(String path, {Json? query}) =>
      _send('GET', path, query: query);

  Future<List<T>> getList<T>(
    String path,
    T Function(Json json) read, {
    Json? query,
  }) async => readList(await _send('GET', path, query: query), read);

  static List<T> readList<T>(Json answer, T Function(Json json) read) => [
    for (final item in answer['data'] as List) read(item as Json),
  ];

  Future<Json> post(String path, {Object? body, bool signedIn = true}) async =>
      (await _send('POST', path, body: () => body, signedIn: signedIn))['data']
          as Json? ??
      const {};

  Future<Json> patch(String path, {Object? body}) async =>
      (await _send('PATCH', path, body: () => body))['data'] as Json? ??
      const {};

  Future<void> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: () => body);

  /// [form] is made again for a retry, because a sent form cannot be reused.
  Future<Json> upload(String path, Future<FormData> Function() form) async =>
      (await _send('POST', path, body: form))['data'] as Json;

  Future<Json> _send(
    String method,
    String path, {
    Json? query,
    FutureOr<Object?> Function()? body,
    bool signedIn = true,
  }) async {
    final token = sessions.current?.accessToken;
    var response = await _request(method, path, query, body, signedIn);
    if (response.statusCode == 401 && signedIn) {
      // Another request may have renewed the token while this one was away.
      final renewed =
          sessions.current != null && sessions.current!.accessToken != token;
      if (renewed || await _renew()) {
        response = await _request(method, path, query, body, signedIn);
      }
    }
    return _read(response);
  }

  Future<Response<Object?>> _request(
    String method,
    String path,
    Json? query,
    FutureOr<Object?> Function()? body,
    bool signedIn,
  ) async {
    final token = signedIn ? sessions.current?.accessToken : null;
    try {
      return await _dio.request<Object?>(
        path,
        queryParameters: query,
        data: await body?.call(),
        options: Options(
          method: method,
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
    } on DioException catch (error) {
      throw switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.unknown => const AppException.offline(),
        _ => _serverError,
      };
    }
  }

  static const _serverError = AppException(
    ErrorCode.server,
    'The server had a problem. Try again in a moment.',
  );

  static Json _read(Response<Object?> response) {
    final status = response.statusCode ?? 0;
    final body = response.data;
    if (status == 204) return const {};
    if (status >= 200 && status < 300 && body is Json) return body;
    if (body case {'error': final Map<Object?, Object?> error}) {
      final fields = error['fields'];
      throw AppException(
        ErrorCode.fromWire('${error['code']}'),
        '${error['message'] ?? _serverError.message}',
        fields: {
          if (fields is Map)
            for (final MapEntry(:key, :value) in fields.entries)
              '$key': '$value',
        },
      );
    }
    throw _serverError;
  }

  /// Renews the token once, however many requests are waiting for it. The
  /// server ends the session if the same refresh token is used twice.
  Future<bool> _renew() =>
      _renewing ??= _refresh().whenComplete(() => _renewing = null);

  Future<bool> _refresh() async {
    final session = sessions.current;
    if (session == null) return false;
    final response = await _request(
      'POST',
      '/auth/refresh',
      null,
      () => {'refreshToken': session.refreshToken},
      false,
    );
    if (response.statusCode == 401) {
      await sessions.end();
      return false;
    }
    final fresh = AuthSession.fromJson(_read(response)['data'] as Json);
    // Signed out while waiting: do not sign back in.
    if (sessions.current == null) return false;
    await sessions.save(
      AuthSession(
        user: session.user,
        accessToken: fresh.accessToken,
        refreshToken: fresh.refreshToken,
      ),
    );
    return true;
  }
}
