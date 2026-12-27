/// One value per error code in API.md, plus [offline] for no connection.
enum ErrorCode {
  validation('VALIDATION_ERROR'),
  splitMismatch('SPLIT_MISMATCH'),
  reasonRequired('REASON_REQUIRED'),
  unauthenticated('UNAUTHENTICATED'),
  forbidden('FORBIDDEN'),
  notFound('NOT_FOUND'),
  conflict('CONFLICT'),
  inviteExpired('INVITE_EXPIRED'),
  fileTooLarge('FILE_TOO_LARGE'),
  unsupportedFile('UNSUPPORTED_FILE'),
  rateLimited('RATE_LIMITED'),
  server('SERVER_ERROR'),
  offline('OFFLINE');

  const ErrorCode(this.wire);
  final String wire;

  static ErrorCode fromWire(String code) => values.firstWhere(
    (value) => value.wire == code,
    orElse: () => ErrorCode.server,
  );
}

class AppException implements Exception {
  const AppException(this.code, this.message, {this.fields = const {}});

  const AppException.offline()
    : this(
        ErrorCode.offline,
        'You are offline. Check your connection and try again.',
      );

  final ErrorCode code;

  /// Written for the user.
  final String message;

  /// Problems with single fields, by API field name.
  final Map<String, String> fields;

  /// Text to show for any error, including unexpected ones.
  static String messageOf(Object error) => error is AppException
      ? error.message
      : 'Something went wrong. Try again.';

  @override
  String toString() => 'AppException(${code.wire})';
}
