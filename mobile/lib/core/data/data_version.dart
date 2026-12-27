import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Goes up after every successful change.
///
/// Everything that reads trip data watches it, so an expense added on one
/// screen reaches the timeline, totals, balances and reports.
class DataVersion extends Notifier<int> {
  @override
  int build() => 0;

  void changed() => state++;
}

final dataVersionProvider = NotifierProvider<DataVersion, int>(DataVersion.new);
