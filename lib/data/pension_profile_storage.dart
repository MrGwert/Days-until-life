import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'pension_profile.dart';

/// Хранит только небольшой локальный профиль пенсионного счётчика.
class PensionProfileStorage {
  PensionProfileStorage({SharedPreferencesAsync? preferences})
      : _preferences = preferences ?? SharedPreferencesAsync();

  static const _profileKey = 'pension_profile_v1';
  final SharedPreferencesAsync _preferences;

  Future<PensionProfile?> load() async {
    final raw = await _preferences.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return PensionProfile.fromMap(decoded);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  Future<void> save(PensionProfile profile) async {
    await _preferences.setString(
      _profileKey,
      jsonEncode(profile.toMap()),
    );
  }
}
