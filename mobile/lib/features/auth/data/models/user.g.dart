// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Preferences _$PreferencesFromJson(Map<String, dynamic> json) => Preferences(
  pushEnabled: json['pushEnabled'] as bool? ?? true,
  askLocation: json['askLocation'] as bool? ?? true,
  currency: json['currency'] as String? ?? 'INR',
);

Map<String, dynamic> _$PreferencesToJson(Preferences instance) =>
    <String, dynamic>{
      'pushEnabled': instance.pushEnabled,
      'askLocation': instance.askLocation,
      'currency': instance.currency,
    };

User _$UserFromJson(Map<String, dynamic> json) => User(
  id: json['id'] as String,
  name: json['name'] as String,
  email: json['email'] as String?,
  phone: json['phone'] as String?,
  preferences: json['preferences'] == null
      ? const Preferences()
      : Preferences.fromJson(json['preferences'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'email': ?instance.email,
  'phone': ?instance.phone,
  'preferences': instance.preferences.toJson(),
};

AuthSession _$AuthSessionFromJson(Map<String, dynamic> json) => AuthSession(
  user: User.fromJson(json['user'] as Map<String, dynamic>),
  accessToken: json['accessToken'] as String,
  refreshToken: json['refreshToken'] as String,
);

Map<String, dynamic> _$AuthSessionToJson(AuthSession instance) =>
    <String, dynamic>{
      'user': instance.user.toJson(),
      'accessToken': instance.accessToken,
      'refreshToken': instance.refreshToken,
    };
