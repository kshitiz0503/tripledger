import '../auth_strings.dart';

/// Checks made before sending, so the user gets an answer at once.
abstract final class AuthValidation {
  static const minPassword = 8;
  static const codeLength = 6;

  /// The server ignores a request for a new code sooner than this.
  static const codeResendWait = Duration(seconds: 60);

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _phone = RegExp(r'^\+[1-9]\d{7,14}$');

  static bool isEmail(String text) => text.contains('@');

  /// Tidies an email or phone. Ten digits are taken as an Indian number,
  /// because the API needs the country code.
  static String normalIdentifier(String text) {
    final trimmed = text.trim();
    if (isEmail(trimmed)) return trimmed.toLowerCase();
    final digits = trimmed.replaceAll(RegExp(r'[\s()-]'), '');
    return RegExp(r'^\d{10}$').hasMatch(digits) ? '+91$digits' : digits;
  }

  static String? name(String text) =>
      text.trim().isEmpty ? AuthStrings.nameMissing : null;

  static String? identifier(String text) {
    if (text.trim().isEmpty) return AuthStrings.identifierMissing;
    final value = normalIdentifier(text);
    final valid = isEmail(value)
        ? _email.hasMatch(value)
        : _phone.hasMatch(value);
    return valid ? null : AuthStrings.identifierInvalid;
  }

  static String? currentPassword(String text) =>
      text.isEmpty ? AuthStrings.passwordMissing : null;

  static String? code(String text) =>
      text.length == codeLength ? null : AuthStrings.codeInvalid;

  static String? newPassword(String text) =>
      text.length < minPassword ? AuthStrings.passwordShort : null;

  static String? repeatPassword(String text, String password) =>
      text == password ? null : AuthStrings.passwordsDiffer;
}
