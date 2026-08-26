import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class StorageService {
  static const String _keyCurrentUser = 'current_user_session';
  static const String _keyThemeMode = 'app_theme_mode';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  /// Saves currently logged-in user to local storage.
  Future<void> saveUserSession(UserModel user) async {
    final jsonStr = jsonEncode(user.toMap(includePassword: false));
    await _prefs.setString(_keyCurrentUser, jsonStr);
  }

  /// Retrieves cached user session if any.
  UserModel? getSavedUserSession() {
    final jsonStr = _prefs.getString(_keyCurrentUser);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return UserModel.fromMap(map);
    } catch (_) {
      return null;
    }
  }

  /// Clears user session on logout.
  Future<void> clearUserSession() async {
    await _prefs.remove(_keyCurrentUser);
  }

  /// Saves theme preference ('dark', 'light', 'system').
  Future<void> saveThemeMode(String mode) async {
    await _prefs.setString(_keyThemeMode, mode);
  }

  /// Retrieves saved theme mode.
  String getThemeMode() {
    return _prefs.getString(_keyThemeMode) ?? 'system';
  }
}
