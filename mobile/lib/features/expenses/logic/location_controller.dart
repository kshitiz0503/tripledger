import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/location_service.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/expense_repository.dart';
import '../data/models/expense.dart';

enum LocationStep {
  /// Reading the settings.
  checking,

  /// Explain why, before the phone asks.
  explain,
  finding,
  found,

  /// The user typed the place.
  typed,
  refused,
  blocked,
  off,
  failed,

  /// The user chose to go without, or turned the setting off.
  none,
}

class LocationState {
  const LocationState(this.step, {this.location, this.attribution});

  final LocationStep step;
  final ExpenseLocation? location;

  /// Credit for the address, which must be shown beside it.
  final String? attribution;

  static const _lowAccuracyM = 100;
  bool get isLowAccuracy => (location?.accuracyM ?? 0) > _lowAccuracyM;

  /// What is saved with the expense. Location never blocks saving.
  ExpenseLocation get value => location ?? const ExpenseLocation.none();
}

/// Location for one new expense: asked for once, only while adding.
class LocationController extends Notifier<LocationState> {
  LocationService get _service => ref.read(locationServiceProvider);

  @override
  LocationState build() {
    _start();
    return const LocationState(LocationStep.checking);
  }

  Future<void> _start() async {
    var wanted = true;
    try {
      final user = await ref.read(profileProvider.future);
      wanted = user.preferences.askLocation;
    } on Exception {
      // Without the setting, still explain before asking.
    }
    if (!ref.mounted) return;
    if (!wanted) return _set(LocationStep.none);
    final access = await _service.access();
    if (!ref.mounted) return;
    if (access == LocationAccess.askable) return _set(LocationStep.explain);
    await _use(access);
  }

  void _set(LocationStep step) => state = LocationState(step);

  /// The user agreed after reading the reason.
  Future<void> allow() async {
    final access = await _service.request();
    if (!ref.mounted) return;
    if (access == LocationAccess.askable) return _set(LocationStep.refused);
    await _use(access);
  }

  Future<void> _use(LocationAccess access) async {
    switch (access) {
      case LocationAccess.askable:
        _set(LocationStep.explain);
      case LocationAccess.blocked:
        _set(LocationStep.blocked);
      case LocationAccess.off:
        _set(LocationStep.off);
      case LocationAccess.granted:
        await _find();
    }
  }

  Future<void> _find() async {
    _set(LocationStep.finding);
    final fix = await _service.current();
    if (!ref.mounted) return;
    if (fix == null) return _set(LocationStep.failed);
    _setFound(fix);
    try {
      final place = await ref
          .read(expenseRepositoryProvider)
          .reverseGeocode(fix.latitude, fix.longitude);
      // The user may have typed a place or skipped in the meantime.
      if (ref.mounted && state.step == LocationStep.found) {
        _setFound(fix, address: place.address, credit: place.attribution);
      }
    } on Exception {
      // The coordinates are enough. An address is optional.
    }
  }

  void _setFound(LocationFix fix, {String? address, String? credit}) =>
      state = LocationState(
        LocationStep.found,
        attribution: credit,
        location: ExpenseLocation(
          source: LocationSource.gps,
          latitude: fix.latitude,
          longitude: fix.longitude,
          accuracyM: fix.accuracyM,
          address: address,
        ),
      );

  /// Checks again, such as after a visit to the phone's settings.
  Future<void> retry() async {
    final access = await _service.access();
    if (!ref.mounted) return;
    if (access == LocationAccess.askable) return allow();
    await _use(access);
  }

  void type(String place) {
    final text = place.trim();
    if (text.isEmpty) return skip();
    state = LocationState(
      LocationStep.typed,
      location: ExpenseLocation(source: LocationSource.manual, address: text),
    );
  }

  void skip() => _set(LocationStep.none);

  Future<void> openSettings() => _service.openSettings();
}

final locationControllerProvider =
    NotifierProvider.autoDispose<LocationController, LocationState>(
      LocationController.new,
    );
