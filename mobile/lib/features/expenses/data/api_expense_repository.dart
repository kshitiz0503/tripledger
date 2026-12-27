import 'package:dio/dio.dart';

import '../../../core/dates/json_dates.dart';
import '../../../core/models/paged.dart';
import '../../../core/network/api_client.dart';
import 'expense_repository.dart';
import 'models/attachment.dart';
import 'models/expense.dart';
import 'models/expense_input.dart';
import 'models/expense_query.dart';
import 'models/history_entry.dart';

class ApiExpenseRepository implements ExpenseRepository {
  ApiExpenseRepository(this._api, {required this.now});

  final ApiClient _api;
  final DateTime Function() now;

  /// The most the server returns at once.
  static const maxPage = 100;

  @override
  Future<Attachment> uploadPhoto(String tripId, LocalPhoto photo) async =>
      Attachment.fromJson(
        await _api.upload(
          '/trips/$tripId/attachments',
          () async => FormData.fromMap({
            'source': photo.source.name,
            if (photo.capturedAt case final time?)
              'capturedAt': const UtcConverter().toJson(time),
            'file': await MultipartFile.fromFile(
              photo.path,
              filename: 'photo.jpg',
              contentType: DioMediaType('image', 'jpeg'),
            ),
          }),
        ),
      );

  /// Links are kept until shortly before they stop working, so scrolling a list
  /// does not ask for the same photo again.
  final _links = <String, PhotoLink>{};
  static const _margin = Duration(minutes: 1);

  @override
  Future<PhotoLink> photoLink(String attachmentId) async {
    final known = _links[attachmentId];
    if (known != null && known.expiresAt.isAfter(now().add(_margin))) {
      return known;
    }
    return _links[attachmentId] = PhotoLink.fromJson(
      await _api.getObject('/attachments/$attachmentId/url'),
    );
  }

  @override
  Future<Expense> create(String tripId, ExpenseInput input) async =>
      Expense.fromJson(
        await _api.post('/trips/$tripId/expenses', body: input.toJson()),
      );

  @override
  Future<Paged<Expense>> list(
    String tripId,
    ExpenseQuery query, {
    int page = 1,
    int limit = 20,
  }) async {
    final answer = await _api.getPage(
      '/trips/$tripId/expenses',
      query: {
        ...query.toQueryParameters(),
        // `from` and `to` mean days where this phone is.
        if (query.from != null || query.to != null)
          'tz': offsetName(now().timeZoneOffset),
        'page': page,
        'limit': limit,
      },
    );
    return Paged(
      items: ApiClient.readList(answer, Expense.fromJson),
      page: page,
      limit: limit,
      total: (answer['meta'] as Json)['total'] as int,
    );
  }

  /// Such as `+05:30`.
  static String offsetName(Duration offset) {
    String two(int value) => value.toString().padLeft(2, '0');
    final minutes = offset.inMinutes.abs();
    return '${offset.isNegative ? '-' : '+'}'
        '${two(minutes ~/ 60)}:${two(minutes % 60)}';
  }

  @override
  Future<Expense> detail(String expenseId) async =>
      Expense.fromJson(await _api.getObject('/expenses/$expenseId'));

  @override
  Future<Expense> edit(String expenseId, ExpenseEdit edit) async =>
      Expense.fromJson(
        await _api.patch('/expenses/$expenseId', body: edit.toJson()),
      );

  @override
  Future<void> delete(String expenseId, {required String reason}) =>
      _api.delete('/expenses/$expenseId', body: {'reason': reason});

  /// Endpoint 35 does not exist yet, so the phone compares with the expenses
  /// of the days around it, using the same rule as API.md.
  @override
  Future<List<Expense>> checkDuplicates(
    String tripId,
    DuplicateCheck check,
  ) async {
    const day = Duration(days: 1);
    final page = await list(
      tripId,
      ExpenseQuery(
        category: check.category,
        // A day wider on each side, because the server counts days in UTC.
        from: check.recordedAt.subtract(day * 2),
        to: check.recordedAt.add(day * 2),
      ),
      limit: maxPage,
    );
    return [
      for (final e in page.items)
        if (e.amount == check.amount &&
            e.recordedAt.difference(check.recordedAt).abs() <= day)
          e,
    ];
  }

  @override
  Future<Expense> confirm(String expenseId, {String? comment}) async =>
      Expense.fromJson(
        await _api.post(
          '/expenses/$expenseId/confirm',
          body: {'comment': ?comment},
        ),
      );

  @override
  Future<Expense> dispute(
    String expenseId,
    DisputeReason reason, {
    String? comment,
  }) async => Expense.fromJson(
    await _api.post(
      '/expenses/$expenseId/dispute',
      body: {'reason': reason.wire, 'comment': ?comment},
    ),
  );

  @override
  Future<void> comment(String expenseId, String text) =>
      _api.post('/expenses/$expenseId/comments', body: {'text': text});

  @override
  Future<List<HistoryEntry>> history(String expenseId) =>
      _api.getList('/expenses/$expenseId/history', HistoryEntry.fromJson);

  @override
  Future<PlaceName> reverseGeocode(double latitude, double longitude) async =>
      PlaceName.fromJson(
        await _api.getObject(
          '/geocode/reverse',
          query: {'latitude': latitude, 'longitude': longitude},
        ),
      );
}
