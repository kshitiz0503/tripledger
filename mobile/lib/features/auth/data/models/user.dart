import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class Preferences {
  const Preferences({
    this.pushEnabled = true,
    this.askLocation = true,
    this.currency = 'INR',
  });
  factory Preferences.fromJson(Map<String, dynamic> json) =>
      _$PreferencesFromJson(json);

  final bool pushEnabled;
  final bool askLocation;
  final String currency;

  Map<String, dynamic> toJson() => _$PreferencesToJson(this);
}

@JsonSerializable()
class User {
  const User({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.preferences = const Preferences(),
  });
  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  final String id;
  final String name;
  final String? email;
  final String? phone;

  /// Only `GET /users/me` returns these. Login does not.
  final Preferences preferences;

  Map<String, dynamic> toJson() => _$UserToJson(this);

  User copyWith({String? name, Preferences? preferences}) => User(
    id: id,
    name: name ?? this.name,
    email: email,
    phone: phone,
    preferences: preferences ?? this.preferences,
  );
}

@JsonSerializable()
class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
  factory AuthSession.fromJson(Map<String, dynamic> json) =>
      _$AuthSessionFromJson(json);

  final User user;
  final String accessToken;
  final String refreshToken;

  Map<String, dynamic> toJson() => _$AuthSessionToJson(this);
}
