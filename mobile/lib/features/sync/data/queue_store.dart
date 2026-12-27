import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../expenses/data/models/attachment.dart';
import '../../expenses/data/models/expense.dart';
import '../../expenses/data/models/expense_input.dart';
import '../logic/queue_item.dart';

/// Keeps the offline queue on this phone, separately for each user.
abstract interface class QueueStore {
  Future<List<QueueItem>> load(String userId);
  Future<void> save(String userId, List<QueueItem> items);

  /// Copies a photo out of the temporary folder, which the phone may empty.
  Future<LocalPhoto> keepPhoto(String userId, LocalPhoto photo);
}

/// Null keeps the queue in memory only, as with sample data.
final queueStoreProvider = Provider<QueueStore?>((ref) => null);

/// One JSON file and one photo folder for each user.
class FileQueueStore implements QueueStore {
  FileQueueStore(this._root);

  final Future<Directory> Function() _root;

  /// Loads and saves run one after another, so a new list cannot replace the
  /// saved one before it has been read.
  Future<void> _last = Future.value();

  Future<Directory> _folder(String userId) async {
    final root = await _root();
    // Ids come from the server. Keep only what is safe in a file name.
    final name = userId.replaceAll(RegExp('[^A-Za-z0-9_-]'), '');
    return Directory('${root.path}/queue/$name').create(recursive: true);
  }

  File _file(Directory folder) => File('${folder.path}/queue.json');

  @override
  Future<LocalPhoto> keepPhoto(String userId, LocalPhoto photo) async {
    final folder = await _folder(userId);
    if (photo.path.startsWith(folder.path)) return photo;
    final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
    final copy = await File(photo.path).copy('${folder.path}/$name');
    return LocalPhoto(
      path: copy.path,
      source: photo.source,
      size: photo.size,
      capturedAt: photo.capturedAt,
    );
  }

  @override
  Future<List<QueueItem>> load(String userId) {
    final loaded = _last.then((_) => _load(userId));
    _last = loaded.then((_) {}, onError: (_) {});
    return loaded;
  }

  Future<List<QueueItem>> _load(String userId) async {
    final folder = await _folder(userId);
    final file = _file(folder);
    if (!file.existsSync()) return const [];
    try {
      final list = jsonDecode(await file.readAsString()) as List;
      return [
        for (final json in list)
          _read(json as Map<String, dynamic>, folder.path),
      ];
    } on Object {
      // Never lose data silently: keep the unreadable file beside the new one.
      await file.rename('${folder.path}/unreadable.json');
      return const [];
    }
  }

  @override
  Future<void> save(String userId, List<QueueItem> items) {
    final saved = _last.then((_) => _save(userId, items));
    // One failed save must not stop the next.
    _last = saved.then((_) {}, onError: (_) {});
    return saved;
  }

  Future<void> _save(String userId, List<QueueItem> items) async {
    final folder = await _folder(userId);
    final open = [
      for (final item in items)
        if (!item.isFinished) item,
    ];
    // Written beside the old file first, so a crash cannot leave half a file.
    final draft = File('${folder.path}/queue.tmp');
    await draft.writeAsString(jsonEncode([for (final i in open) _write(i)]));
    await draft.rename(_file(folder).path);

    final used = {
      for (final item in open)
        for (final photo in item.photos) _name(photo.path),
    };
    await for (final file in folder.list()) {
      if (file.path.endsWith('.jpg') && !used.contains(_name(file.path))) {
        await file.delete();
      }
    }
  }

  static String _name(String path) => path.split('/').last;

  Map<String, Object?> _write(QueueItem i) => {
    'id': i.id,
    'tripId': i.tripId,
    'title': i.title,
    'amount': i.amount,
    'expenseId': i.expenseId,
    'tries': i.tries,
    'status': i.status.name,
    'message': i.message,
    'input': i.input?.toJson(),
    'edit': i.edit?.toJson(),
    'photos': [
      for (final p in i.photos)
        {
          // iOS can move the app's folder, so only the name is kept.
          'name': _name(p.path),
          'source': p.source.name,
          'size': p.size,
          'capturedAt': p.capturedAt?.toUtc().toIso8601String(),
          'uploadedId': i.uploaded[p.path],
        },
    ],
  };

  QueueItem _read(Map<String, dynamic> json, String folder) {
    final photos = <LocalPhoto>[];
    final uploaded = <String, String>{};
    for (final p in (json['photos'] as List).cast<Map<String, dynamic>>()) {
      final path = '$folder/${p['name']}';
      photos.add(
        LocalPhoto(
          path: path,
          source: PhotoSource.values.byName(p['source'] as String),
          size: p['size'] as int,
          capturedAt: DateTime.tryParse('${p['capturedAt']}'),
        ),
      );
      if (p['uploadedId'] case final String id) uploaded[path] = id;
    }
    final status = QueueStatus.values.byName(json['status'] as String);
    final input = json['input'] as Map<String, dynamic>?;
    final edit = json['edit'] as Map<String, dynamic>?;
    return QueueItem(
      id: json['id'] as String,
      tripId: json['tripId'] as String,
      title: json['title'] as String,
      amount: json['amount'] as int,
      expenseId: json['expenseId'] as String?,
      tries: json['tries'] as int,
      message: json['message'] as String?,
      input: input == null ? null : ExpenseInput.fromJson(input),
      edit: edit == null ? null : ExpenseEdit.fromJson(edit),
      photos: photos,
      uploaded: uploaded,
      // A send that was cut off is tried again. A conflict is checked again.
      status: status == QueueStatus.refused || status == QueueStatus.failed
          ? status
          : QueueStatus.waiting,
    );
  }
}
