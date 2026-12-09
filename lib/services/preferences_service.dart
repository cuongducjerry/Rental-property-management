import 'package:shared_preferences/shared_preferences.dart';

/// Luu tru cuc bo bang SharedPreferences (Module 9 - Local Storage).
///
/// Dung de ghi nho email dang nhap va lua chon giao dien sang/toi.
class PreferencesService {
  static const _keyRememberedEmail = 'remembered_email';
  static const _keyDarkMode = 'dark_mode';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String?> getRememberedEmail() async =>
      (await _prefs).getString(_keyRememberedEmail);

  Future<void> setRememberedEmail(String? email) async {
    final prefs = await _prefs;
    if (email == null || email.isEmpty) {
      await prefs.remove(_keyRememberedEmail);
    } else {
      await prefs.setString(_keyRememberedEmail, email);
    }
  }

  Future<bool> getDarkMode() async => (await _prefs).getBool(_keyDarkMode) ?? false;

  Future<void> setDarkMode(bool value) async =>
      (await _prefs).setBool(_keyDarkMode, value);
}
