import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/models/user.dart';
import '../../auth/logic/session_controller.dart';
import '../data/profile_repository.dart';

/// My profile and preferences.
class ProfileController extends AsyncNotifier<User> {
  @override
  Future<User> build() {
    ref.watch(myIdProvider);
    return ref.watch(profileRepositoryProvider).me();
  }

  Future<void> change({
    String? name,
    bool? pushEnabled,
    bool? askLocation,
  }) async {
    final user = await ref
        .read(profileRepositoryProvider)
        .update(name: name, pushEnabled: pushEnabled, askLocation: askLocation);
    ref.read(sessionProvider.notifier).userChanged(user);
    state = AsyncData(user);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => ref
      .read(profileRepositoryProvider)
      .changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
}

final profileProvider = AsyncNotifierProvider<ProfileController, User>(
  ProfileController.new,
);
