import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/models/user.dart';

abstract interface class ProfileRepository {
  Future<User> me();
  Future<User> update({String? name, bool? pushEnabled, bool? askLocation});
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

/// Set in `app/data_source.dart`.
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => throw UnimplementedError(),
);
