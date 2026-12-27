import 'dart:convert';
import 'dart:io';

/// The code in the newest message to [email]. [outbox] is the backend's
/// EMAIL_OUTBOX_DIR, where `EMAIL_DRIVER=file` writes messages.
String emailedCode(String outbox, String email) {
  final files = Directory(outbox).listSync().whereType<File>().toList()
    ..sort((a, b) => b.path.compareTo(a.path));
  final message = files
      .map((file) => file.readAsStringSync())
      .firstWhere((text) => text.contains('To: $email'));
  final text = message
      .split('Content-Transfer-Encoding: base64')[1]
      .split('--')
      .first
      .replaceAll(RegExp(r'\s'), '');
  return RegExp(r'\b\d{6}\b').firstMatch(utf8.decode(base64.decode(text)))![0]!;
}
