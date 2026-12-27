import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/clock.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/logic/session_controller.dart';
import '../../expenses/data/expense_repository.dart';
import '../../expenses/data/models/attachment.dart';
import '../../expenses/data/models/expense.dart';
import '../../expenses/logic/expense_actions.dart';
import '../data/queue_store.dart';
import 'queue_item.dart';

export 'queue_item.dart';

/// Items at start. The gallery uses this to show every state.
final initialQueueProvider = Provider<List<QueueItem>>((ref) => const []);

/// The offline queue. With the real API it is also kept in a [QueueStore], so
/// it survives closing the app.
class SyncQueue extends Notifier<List<QueueItem>> {
  bool _running = false;

  late String _userId;
  QueueStore? get _store => ref.read(queueStoreProvider);

  @override
  List<QueueItem> build() {
    // Another person who signs in must not send this person's expenses.
    _userId = ref.watch(myIdProvider);
    if (ref.watch(queueStoreProvider) != null && _userId.isNotEmpty) {
      _load(_userId).ignore();
    }
    return ref.watch(initialQueueProvider);
  }

  @override
  set state(List<QueueItem> items) {
    super.state = items;
    if (_userId.isNotEmpty) _store?.save(_userId, items).ignore();
  }

  Future<void> _load(String userId) async {
    final saved = await _store!.load(userId);
    if (!ref.mounted || _userId != userId || saved.isEmpty) return;
    final here = {for (final item in state) item.id};
    state = [
      for (final item in saved)
        if (!here.contains(item.id)) item,
      ...state,
    ];
    await syncAll();
  }

  Future<void> add(QueueItem item) async {
    final store = _store;
    var kept = item;
    if (store != null) {
      final photos = <LocalPhoto>[];
      final uploaded = <String, String>{};
      for (final photo in item.photos) {
        final copy = await store.keepPhoto(_userId, photo);
        photos.add(copy);
        if (item.uploaded[photo.path] case final id?) uploaded[copy.path] = id;
      }
      kept = item.withPhotos(photos, uploaded);
    }
    state = [...state.where((old) => old.id != item.id), kept];
  }

  /// Signing out removes what was not sent, after a warning.
  void clear() => state = const [];

  void remove(String id) => state = [
    for (final item in state)
      if (item.id != id) item,
  ];

  void clearFinished() => state = [
    for (final item in state)
      if (!item.isFinished) item,
  ];

  QueueItem? _find(String id) =>
      state.where((item) => item.id == id).firstOrNull;

  void _update(String id, QueueItem Function(QueueItem item) change) =>
      state = [for (final item in state) item.id == id ? change(item) : item];

  /// Sends everything that can be sent, in order.
  Future<void> syncAll() async {
    if (_running) return;
    _running = true;
    try {
      final ids = [
        for (final item in state)
          if (item.status == QueueStatus.waiting ||
              item.status == QueueStatus.failed)
            item.id,
      ];
      for (final id in ids) {
        if (!ref.mounted) return;
        await _send(id);
        // Still offline: the rest would fail too.
        if (_find(id)?.status == QueueStatus.waiting) break;
      }
    } finally {
      _running = false;
    }
  }

  Future<void> retry(String id) async {
    if (_running) return;
    _running = true;
    try {
      await _send(id);
    } finally {
      _running = false;
    }
  }

  Future<void> _send(String id) async {
    final item = _find(id);
    if (item == null || item.isFinished) return;
    final started = ref.read(clockProvider)();
    _update(
      id,
      (i) => i.copyWith(status: QueueStatus.sending, tries: i.tries + 1),
    );
    try {
      final expense = await _sendItem(item);
      if (!ref.mounted) return;
      final repeated =
          !item.isEdit &&
          item.tries > 0 &&
          expense.serverCreatedAt.isBefore(started);
      _update(
        id,
        (i) => i.copyWith(
          status: repeated ? QueueStatus.alreadySaved : QueueStatus.done,
          finishedAt: ref.read(clockProvider)(),
        ),
      );
    } on AppException catch (error) {
      if (ref.mounted) await _failed(item, error);
    } on Exception catch (error) {
      if (ref.mounted) {
        _update(
          id,
          (i) => i.copyWith(
            status: QueueStatus.failed,
            message: AppException.messageOf(error),
          ),
        );
      }
    }
  }

  Future<Expense> _sendItem(QueueItem item) async {
    final actions = ref.read(expenseActionsProvider);
    final ids = await actions.upload(
      item.tripId,
      item.photos,
      item.uploaded,
      onProgress: (sent) =>
          _update(item.id, (i) => i.copyWith(photosSent: sent)),
    );
    final edit = item.edit;
    if (edit == null) {
      return actions.create(item.tripId, item.input!.withAttachments(ids));
    }
    return actions.edit(
      item.expenseId!,
      ids.isEmpty
          ? edit
          : edit.copyWith(attachmentIds: [...?edit.attachmentIds, ...ids]),
    );
  }

  Future<void> _failed(QueueItem item, AppException error) async {
    if (item.isEdit && error.code == ErrorCode.conflict) {
      final latest = await _latest(item.expenseId!);
      if (!ref.mounted) return;
      _update(
        item.id,
        (i) => i.copyWith(status: QueueStatus.conflict, latest: latest),
      );
      return;
    }
    final status = switch (error.code) {
      ErrorCode.offline => QueueStatus.waiting,
      ErrorCode.server ||
      ErrorCode.rateLimited ||
      ErrorCode.unauthenticated => QueueStatus.failed,
      _ => QueueStatus.refused,
    };
    _update(item.id, (i) => i.copyWith(status: status, message: error.message));
  }

  Future<Expense?> _latest(String expenseId) async {
    try {
      return await ref.read(expenseRepositoryProvider).detail(expenseId);
    } on AppException {
      return null;
    }
  }

  /// Applies my edit on top of the version now on the server.
  Future<void> keepMine(String id) async {
    final item = _find(id);
    final latest = item?.latest;
    if (item == null || latest == null) return;
    _update(
      id,
      (i) => i.copyWith(edit: item.edit!.copyWith(version: latest.version)),
    );
    await retry(id);
  }
}

final syncQueueProvider = NotifierProvider<SyncQueue, List<QueueItem>>(
  SyncQueue.new,
);

/// How many items still need to be sent or looked at.
final queueCountProvider = Provider<int>(
  (ref) =>
      ref.watch(syncQueueProvider).where((item) => !item.isFinished).length,
);
