import 'package:flutter/foundation.dart';

import '../services/preferences_service.dart';

/// Cai dat cuc bo cua ung dung: che do toi, email da ghi nho.
class SettingsProvider extends ChangeNotifier {
  final PreferencesService _prefs;

  SettingsProvider(this._prefs);

  bool _darkMode = false;
  String? _rememberedEmail;

  bool get darkMode => _darkMode;
  String? get rememberedEmail => _rememberedEmail;

  /// Doc du lieu da luu khi mo ung dung.
  Future<void> load() async {
    _darkMode = await _prefs.getDarkMode();
    _rememberedEmail = await _prefs.getRememberedEmail();
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    notifyListeners();
    await _prefs.setDarkMode(value);
  }

  Future<void> setRememberedEmail(String? email) async {
    _rememberedEmail = email;
    await _prefs.setRememberedEmail(email);
  }
}
