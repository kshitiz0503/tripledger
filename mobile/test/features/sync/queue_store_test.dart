import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/features/expenses/data/models/attachment.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/sync/data/queue_store.dart';
import 'package:tripledger/features/sync/logic/queue_item.dart';

void main() {
  late Directory root;
  late FileQueueStore store;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('queue');
    store = FileQueueStore(() async => root);
  });
  tearDown(() => root.delete(recursive: true));

  Future<QueueItem> item({QueueStatus status = QueueStatus.sending}) async {
    final source = File('${root.path}/taken.jpg')..writeAsBytesSync([1, 2, 3]);
    final photo = await store.keepPhoto(
      'me',
      LocalPhoto(path: source.path, source: PhotoSource.camera, size: 3),
    );
    source.deleteSync();
    return QueueItem(
      id: 'c1',
      tripId: 't1',
      title: 'Tea',
      amount: 10001,
      photos: [photo],
      uploaded: {photo.path: 'server-id'},
      status: status,
      tries: 2,
      input: ExpenseInput(
        clientId: 'c1',
        description: 'Tea',
        amount: 10001,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.cash,
        paidBy: 'a',
        attachmentIds: const [],
        recordedAt: DateTime.utc(2026, 12, 27, 9),
        location: const ExpenseLocation.none(),
        split: const SplitInput(
          method: SplitMethod.percent,
          participants: [
            SplitEntry('a', basisPoints: 3333),
            SplitEntry('b', basisPoints: 6667),
          ],
        ),
      ),
    );
  }

  test('survives closing the app, with its photo', () async {
    final before = await item();
    await store.save('me', [before]);
    final after = (await FileQueueStore(() async => root).load('me')).single;
    expect(after.input!.toJson(), before.input!.toJson());
    expect(after.status, QueueStatus.waiting);
    expect(after.tries, 2);
    expect(File(after.photos.single.path).readAsBytesSync(), [1, 2, 3]);
    expect(after.uploaded[after.photos.single.path], 'server-id');
  });

  test('each user has their own queue', () async {
    await store.save('me', [await item()]);
    expect(await store.load('someone-else'), isEmpty);
  });

  test('sent items and their photos are removed', () async {
    final sent = await item(status: QueueStatus.done);
    await store.save('me', [sent]);
    expect(await store.load('me'), isEmpty);
    expect(File(sent.photos.single.path).existsSync(), isFalse);
  });

  test('a damaged file is set aside, not deleted', () async {
    await store.save('me', [await item()]);
    File('${root.path}/queue/me/queue.json').writeAsStringSync('{');
    expect(await store.load('me'), isEmpty);
    expect(File('${root.path}/queue/me/unreadable.json').existsSync(), isTrue);
  });
}
