import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';

/// Progress and errors of a form or button that sends something.
mixin SubmitState<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  bool submitting = false;
  AppException? failure;

  /// The server's message for one field.
  String? fieldError(String field) => failure?.fields[field];

  /// What to show for the whole form. Fields in [shown] display their own.
  String? formError([Set<String> shown = const {}]) {
    final error = failure;
    if (error == null) return null;
    if (error.fields.isEmpty) return error.message;
    // The server's general message says to check "the highlighted fields", so
    // problems that no field shows are named here instead.
    final unseen = [
      for (final MapEntry(key: field, value: text) in error.fields.entries)
        if (!shown.contains(field)) text,
    ];
    return unseen.isEmpty ? null : unseen.toSet().join('\n');
  }

  /// Runs [action] once at a time. Returns true if it worked.
  Future<bool> submit(Future<void> Function() action) async {
    if (submitting) return false;
    setState(() {
      submitting = true;
      failure = null;
    });
    AppException? error;
    try {
      await action();
    } on AppException catch (e) {
      error = e;
    } on Exception catch (e) {
      error = AppException(ErrorCode.server, AppException.messageOf(e));
    }
    if (!mounted) return error == null;
    setState(() {
      submitting = false;
      failure = error;
    });
    return error == null;
  }
}
