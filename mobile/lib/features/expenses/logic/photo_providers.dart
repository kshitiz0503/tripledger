import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/expense_repository.dart';
import '../data/models/attachment.dart';

/// A link to view a photo. Links last 10 minutes, so each screen asks again.
final photoLinkProvider = FutureProvider.autoDispose.family<PhotoLink, String>(
  (ref, attachmentId) =>
      ref.watch(expenseRepositoryProvider).photoLink(attachmentId),
);
