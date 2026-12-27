import '../../../core/network/api_client.dart';
import '../../auth/data/models/user.dart';
import 'profile_repository.dart';

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);

  final ApiClient _api;

  Future<User> _keep(Json json) async {
    final user = User.fromJson(json);
    await _api.sessions.saveUser(user);
    return user;
  }

  @override
  Future<User> me() async => _keep(await _api.getObject('/users/me'));

  @override
  Future<User> update({
    String? name,
    bool? pushEnabled,
    bool? askLocation,
  }) async => _keep(
    await _api.patch(
      '/users/me',
      body: {
        'name': ?name,
        if (pushEnabled != null || askLocation != null)
          'preferences': {
            'pushEnabled': ?pushEnabled,
            'askLocation': ?askLocation,
          },
      },
    ),
  );

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _api.patch(
    '/users/me/password',
    body: {'currentPassword': currentPassword, 'newPassword': newPassword},
  );
}
