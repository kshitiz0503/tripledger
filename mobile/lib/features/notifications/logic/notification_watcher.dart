import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/data/data_version.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/logic/session_controller.dart';
import '../data/notification_repository.dart';

/// Asks for the unread count now and then while the app is open. When it has
/// changed, something happened in a trip, so everything on screen reloads.
///
/// Push messages would replace this. They need Firebase, and for iPhone a paid
/// Apple account.
class NotificationWatcher {
  NotificationWatcher(this._ref);

  static const interval = Duration(seconds: 30);

  final Ref _ref;
  Timer? _timer;
  bool _checking = false;
  int? _last;
  String? _lastFor;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => check());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// The count that is on screen now.
  void saw(int count) {
    _last = count;
    _lastFor = _ref.read(sessionProvider)?.user.id;
  }

  Future<void> check() async {
    final me = _ref.read(sessionProvider)?.user.id;
    if (_checking || me == null) return;
    if (!_ref.read(featureFlagsProvider).notifications) return;
    _checking = true;
    try {
      final count = await _ref
          .read(notificationRepositoryProvider)
          .unreadCount();
      if (!_ref.mounted || _ref.read(sessionProvider)?.user.id != me) return;
      final known = _lastFor == me ? _last : null;
      saw(count);
      if (known != null && known != count) {
        _ref.read(dataVersionProvider.notifier).changed();
      }
    } on AppException {
      // Offline, or the server is down. The next check tries again.
    } finally {
      _checking = false;
    }
  }
}

final notificationWatcherProvider = Provider<NotificationWatcher>((ref) {
  final watcher = NotificationWatcher(ref);
  ref.onDispose(watcher.stop);
  return watcher;
});
