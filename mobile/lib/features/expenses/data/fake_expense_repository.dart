import 'dart:math';

import '../../../core/errors/app_exception.dart';
import '../../../core/models/paged.dart';
import '../../../core/money/money_format.dart';
import '../../../dev/fake_store.dart';
import '../../notifications/data/models/app_notification.dart';
import '../logic/split_calculator.dart';
import 'expense_repository.dart';
import 'models/attachment.dart';
import 'models/expense.dart';
import 'models/expense_input.dart';
import 'models/expense_query.dart';
import 'models/history_entry.dart';

class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository(this._store);

  final FakeStore _store;

  static const _maxBytes = 10 * 1024 * 1024;

  // ---- photos

  @override
  Future<Attachment> uploadPhoto(String tripId, LocalPhoto photo) =>
      _store.run(() {
        _requireWrite(tripId);
        if (photo.size > _maxBytes) {
          throw const AppException(
            ErrorCode.fileTooLarge,
            'This photo is over 10 MB. Choose a smaller one.',
          );
        }
        final attachment = Attachment(
          id: _store.newId(),
          source: photo.source,
          mimeType: 'image/jpeg',
          size: photo.size,
          uploadedAt: _store.now().toUtc(),
        );
        _store.photos[attachment.id] = FakePhoto(
          attachment,
          tripId: tripId,
          url: photo.path.startsWith('asset:')
              ? photo.path
              : Uri.file(photo.path).toString(),
        );
        return attachment;
      });

  @override
  Future<PhotoLink> photoLink(String attachmentId) => _store.run(() {
    final photo =
        _store.photos[attachmentId] ?? (throw FakeStore.notFound('Photo'));
    _store.access(photo.tripId);
    return PhotoLink(
      url: photo.url,
      expiresAt: _store.now().toUtc().add(const Duration(minutes: 10)),
    );
  });

  // ---- create

  void _requireWrite(String tripId) {
    if (!_store.permissions(tripId).canAddExpense) throw FakeStore.forbidden();
  }

  void _requireActive(String tripId, String userId, String field) {
    if (!(_store.memberOf(tripId, userId)?.isActive ?? false)) {
      throw FakeStore.invalid(field, 'This person is no longer in the trip.');
    }
  }

  List<AttachmentRef> _attachments(String tripId, List<String> ids) {
    if (ids.isEmpty) {
      throw FakeStore.invalid(
        'attachmentIds',
        'Attach at least one photo as proof.',
      );
    }
    return [
      for (final id in ids)
        if (_store.photos[id] case final photo? when photo.tripId == tripId)
          AttachmentRef(id: id, source: photo.attachment.source)
        else
          throw FakeStore.notFound('Photo'),
    ];
  }

  ExpenseSplit _split(String tripId, int amount, SplitInput input) {
    final shares = calculateShares(amount, input);
    return ExpenseSplit(
      method: input.method,
      participants: [
        for (final (i, entry) in input.participants.indexed)
          SplitShare(
            userId: entry.userId,
            name: _store.person(entry.userId).name,
            share: shares[i],
          ),
      ],
    );
  }

  /// Confirmed if the payer is the person making the change.
  ExpenseStatus _statusFor(String tripId, String paidBy) {
    if (paidBy == _store.me) return ExpenseStatus.confirmed;
    return _store.trip(tripId).input.requirePayerConfirmation
        ? ExpenseStatus.pending
        : ExpenseStatus.recorded;
  }

  @override
  Future<Expense> create(String tripId, ExpenseInput input) => _store.run(() {
    _requireWrite(tripId);
    final repeated = _store.expenses.values.where(
      (e) => e.clientId == input.clientId && e.addedBy.id == _store.me,
    );
    if (repeated.isNotEmpty) return repeated.first;

    if (input.description.trim().isEmpty) {
      throw FakeStore.invalid('description', 'Enter a description.');
    }
    if (input.amount <= 0) {
      throw FakeStore.invalid('amount', 'Enter an amount above ₹0.');
    }
    _requireActive(tripId, input.paidBy, 'paidBy');
    for (final entry in input.split.participants) {
      _requireActive(tripId, entry.userId, 'split');
    }
    final now = _store.now().toUtc();
    final expense = Expense(
      id: _store.newId(),
      tripId: tripId,
      clientId: input.clientId,
      description: input.description.trim(),
      amount: input.amount,
      currency: input.currency,
      category: input.category,
      paymentMethod: input.paymentMethod,
      paidBy: _store.person(input.paidBy),
      addedBy: _store.person(_store.me),
      status: _statusFor(tripId, input.paidBy),
      isEdited: false,
      version: 1,
      attachments: _attachments(tripId, input.attachmentIds),
      location: input.location,
      split: _split(tripId, input.amount, input.split),
      recordedAt: input.recordedAt.toUtc(),
      serverCreatedAt: now,
    );
    _store.expenses[expense.id] = expense;
    _store.addHistory(expense.id, HistoryAction.created);

    final money = formatPaise(expense.amount);
    _tell(
      expense,
      _splitPeople(expense).where((id) => id != expense.paidBy.id),
      NotificationType.expenseAdded,
      'added ${expense.description} ($money)',
    );
    _tell(
      expense,
      [expense.paidBy.id],
      expense.status == ExpenseStatus.pending
          ? NotificationType.confirmationRequested
          : NotificationType.expenseAdded,
      'recorded ${expense.description} ($money) as paid by you. '
      'Is this right?',
    );
    return expense;
  });

  Iterable<String> _splitPeople(Expense e) =>
      e.split.participants.map((p) => p.userId);

  void _tell(
    Expense expense,
    Iterable<String> people,
    NotificationType type,
    String what,
  ) => _store.notify(
    people,
    type,
    '${_store.person(_store.me).name} $what',
    tripId: expense.tripId,
    expenseId: expense.id,
  );

  // ---- read

  bool _matches(Expense e, ExpenseQuery q) {
    final text = '${e.description} ${e.location.address ?? ''}'.toLowerCase();
    final local = e.recordedAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    return text.contains(q.search.trim().toLowerCase()) &&
        (q.paidBy == null || e.paidBy.id == q.paidBy) &&
        (q.addedBy == null || e.addedBy.id == q.addedBy) &&
        (q.category == null || e.category == q.category) &&
        (q.paymentMethod == null || e.paymentMethod == q.paymentMethod) &&
        (q.status == null || e.status == q.status) &&
        (!q.editedOnly || e.isEdited) &&
        (q.from == null || !day.isBefore(q.from!)) &&
        (q.to == null || !day.isAfter(q.to!));
  }

  @override
  Future<Paged<Expense>> list(
    String tripId,
    ExpenseQuery query, {
    int page = 1,
    int limit = 20,
  }) => _store.run(() {
    _store.access(tripId);
    final found = [
      for (final e in _store.expensesOf(
        tripId,
        withDeleted: query.includeDeleted,
      ))
        if (_matches(e, query)) e,
    ];
    return Paged(
      items: found.skip((page - 1) * limit).take(limit).toList(),
      page: page,
      limit: limit,
      total: found.length,
    );
  });

  @override
  Future<Expense> detail(String expenseId) =>
      _store.run(() => _store.expense(expenseId));

  @override
  Future<List<HistoryEntry>> history(String expenseId) => _store.run(() {
    _store.expense(expenseId);
    return List.of(_store.history[expenseId]!)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  });

  @override
  Future<List<Expense>> checkDuplicates(String tripId, DuplicateCheck check) =>
      _store.run(() {
        _store.access(tripId);
        double distance(Expense e) {
          final place = e.location;
          if (check.latitude == null || !place.hasGps) return double.infinity;
          return pow(place.latitude! - check.latitude!, 2) +
              pow(place.longitude! - check.longitude!, 2).toDouble();
        }

        return [
          for (final e in _store.expensesOf(tripId))
            if (e.amount == check.amount &&
                e.category == check.category &&
                e.recordedAt.difference(check.recordedAt).abs() <=
                    const Duration(hours: 24))
              e,
        ]..sort((a, b) => distance(a).compareTo(distance(b)));
      });

  // ---- change

  @override
  Future<Expense> edit(String expenseId, ExpenseEdit edit) => _store.run(() {
    final old = _store.expense(expenseId);
    final tripId = old.tripId;
    if (!_store.permissions(tripId).canEdit(old)) throw FakeStore.forbidden();
    if (edit.version != old.version) {
      throw const AppException(
        ErrorCode.conflict,
        'Someone else changed this expense. Open it again to see the latest '
        'version.',
      );
    }
    final amount = edit.amount ?? old.amount;
    final paidBy = edit.paidBy ?? old.paidBy.id;
    if (amount <= 0) {
      throw FakeStore.invalid('amount', 'Enter an amount above ₹0.');
    }
    final important = amount != old.amount || paidBy != old.paidBy.id;
    if (important && (edit.reason ?? '').trim().isEmpty) {
      throw const AppException(
        ErrorCode.reasonRequired,
        'Say why the amount or payer changed.',
        fields: {'reason': 'Enter a reason.'},
      );
    }
    if (edit.paidBy != null) _requireActive(tripId, paidBy, 'paidBy');

    final updated = old.copyWith(
      description: edit.description?.trim(),
      amount: amount,
      category: edit.category,
      paymentMethod: edit.paymentMethod,
      paidBy: _store.person(paidBy),
      attachments: edit.attachmentIds == null
          ? null
          : _attachments(tripId, edit.attachmentIds!),
      split: edit.split != null
          ? _split(tripId, amount, edit.split!)
          : _rescale(old, amount),
      status: important ? _statusFor(tripId, paidBy) : old.status,
      isEdited: true,
      version: old.version + 1,
    );
    final changes = _changes(old, updated);
    if (changes.isEmpty) return old;
    _store.expenses[expenseId] = updated;
    _store.addHistory(
      expenseId,
      HistoryAction.edited,
      changes: changes,
      reason: edit.reason?.trim(),
    );
    _tell(
      updated,
      {updated.paidBy.id, ..._splitPeople(updated)},
      NotificationType.expenseEdited,
      'edited ${updated.description}',
    );
    return updated;
  });

  /// Equal splits are worked out again. Others are scaled in proportion.
  ExpenseSplit _rescale(Expense old, int amount) {
    final people = old.split.participants;
    if (amount == old.amount) return old.split;
    final shares = old.split.method == SplitMethod.equal
        ? calculateShares(
            amount,
            SplitInput(
              method: SplitMethod.equal,
              participants: [for (final p in people) SplitEntry(p.userId)],
            ),
          )
        : scaleShares(amount, [for (final p in people) p.share], old.amount);
    return ExpenseSplit(
      method: old.split.method,
      participants: [
        for (final (i, p) in people.indexed)
          SplitShare(userId: p.userId, name: p.name, share: shares[i]),
      ],
    );
  }

  List<FieldChange> _changes(Expense a, Expense b) {
    String shares(Expense e) =>
        [for (final p in e.split.participants) '${p.userId}${p.share}'].join();
    String photos(Expense e) => [for (final p in e.attachments) p.id].join();
    return [
      if (a.description != b.description)
        FieldChange(
          field: 'description',
          from: a.description,
          to: b.description,
        ),
      if (a.amount != b.amount)
        FieldChange(field: 'amount', from: a.amount, to: b.amount),
      if (a.category != b.category)
        FieldChange(
          field: 'category',
          from: a.category.name,
          to: b.category.name,
        ),
      if (a.paymentMethod != b.paymentMethod)
        FieldChange(
          field: 'paymentMethod',
          from: a.paymentMethod.name,
          to: b.paymentMethod.name,
        ),
      if (a.paidBy != b.paidBy)
        FieldChange(field: 'paidBy', from: a.paidBy.id, to: b.paidBy.id),
      if (a.split.method != b.split.method || shares(a) != shares(b))
        FieldChange(
          field: 'split',
          from: a.split.method.name,
          to: b.split.method.name,
        ),
      if (photos(a) != photos(b))
        FieldChange(
          field: 'attachmentIds',
          from: [for (final p in a.attachments) p.id],
          to: [for (final p in b.attachments) p.id],
        ),
    ];
  }

  @override
  Future<void> delete(String expenseId, {required String reason}) =>
      _store.run(() {
        final expense = _store.expense(expenseId);
        if (!_store.permissions(expense.tripId).canDelete(expense)) {
          throw FakeStore.forbidden();
        }
        if (reason.trim().isEmpty) {
          throw const AppException(
            ErrorCode.reasonRequired,
            'Enter a reason for deleting this expense.',
          );
        }
        _store.expenses[expenseId] = expense.copyWith(
          deletedAt: _store.now().toUtc(),
          version: expense.version + 1,
        );
        _store.addHistory(
          expenseId,
          HistoryAction.deleted,
          reason: reason.trim(),
        );
        _tell(
          expense,
          {expense.paidBy.id, ..._splitPeople(expense)},
          NotificationType.expenseDeleted,
          'deleted ${expense.description}',
        );
      });

  Expense _setStatus(Expense expense, ExpenseStatus status) =>
      _store.expenses[expense.id] = expense.copyWith(
        status: status,
        version: expense.version + 1,
      );

  FieldChange _statusChange(Expense old, ExpenseStatus status) =>
      FieldChange(field: 'status', from: old.status.name, to: status.name);

  @override
  Future<Expense> confirm(String expenseId, {String? comment}) =>
      _store.run(() {
        final expense = _store.expense(expenseId);
        if (!_store.permissions(expense.tripId).canConfirm(expense)) {
          throw FakeStore.forbidden();
        }
        _store.addHistory(
          expenseId,
          HistoryAction.confirmed,
          changes: [_statusChange(expense, ExpenseStatus.confirmed)],
          comment: comment,
        );
        _tell(
          expense,
          [expense.addedBy.id],
          NotificationType.expenseConfirmed,
          'confirmed ${expense.description} (${formatPaise(expense.amount)})',
        );
        return _setStatus(expense, ExpenseStatus.confirmed);
      });

  @override
  Future<Expense> dispute(
    String expenseId,
    DisputeReason reason, {
    String? comment,
  }) => _store.run(() {
    final expense = _store.expense(expenseId);
    if (!_store.permissions(expense.tripId).canDispute(expense)) {
      throw FakeStore.forbidden();
    }
    if (reason == DisputeReason.other && (comment ?? '').trim().isEmpty) {
      throw FakeStore.invalid('comment', 'Say what is wrong.');
    }
    _store.addHistory(
      expenseId,
      HistoryAction.disputed,
      changes: [_statusChange(expense, ExpenseStatus.disputed)],
      reason: reason.wire,
      comment: comment?.trim(),
    );
    _tell(
      expense,
      {
        expense.addedBy.id,
        expense.paidBy.id,
        for (final m in _store.members[expense.tripId]!)
          if (m.isAdmin && m.isActive) m.userId,
      },
      NotificationType.expenseDisputed,
      'disputed ${expense.description}',
    );
    return _setStatus(expense, ExpenseStatus.disputed);
  });

  @override
  Future<void> comment(String expenseId, String text) => _store.run(() {
    final expense = _store.expense(expenseId);
    if (!_store.permissions(expense.tripId).canComment) {
      throw FakeStore.forbidden();
    }
    if (text.trim().isEmpty) {
      throw FakeStore.invalid('text', 'Write a comment first.');
    }
    _store.addHistory(expenseId, HistoryAction.commented, comment: text.trim());
    _tell(
      expense,
      [expense.addedBy.id, expense.paidBy.id],
      NotificationType.expenseCommented,
      'commented on ${expense.description}',
    );
  });

  // ---- places

  static const _nearby = 0.05;

  /// Knows only the places in the sample data, within about 5 km.
  @override
  Future<PlaceName> reverseGeocode(double latitude, double longitude) =>
      _store.run(() {
        ExpenseLocation? nearest;
        var shortest = _nearby;
        for (final place in _store.expenses.values.map((e) => e.location)) {
          if (!place.hasGps || place.address == null) continue;
          final distance =
              (place.latitude! - latitude).abs() +
              (place.longitude! - longitude).abs();
          if (distance < shortest) {
            shortest = distance;
            nearest = place;
          }
        }
        if (nearest != null) {
          return PlaceName(
            address: nearest.address,
            attribution: '© OpenStreetMap contributors',
          );
        }
        return const PlaceName();
      });
}
