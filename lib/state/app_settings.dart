import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user settings (profile + appearance + onboarding flag).
/// Persisted in app data via [SharedPreferences] until the user clears
/// the app's storage.
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs)
      : _profileName = _prefs.getString(_kName) ?? 'Player',
        _profileIcon = _prefs.getString(_kIcon) ?? '★',
        _themeMode = ThemeMode.values.asMap().containsKey(
                _prefs.getInt(_kTheme) ?? -1)
            ? ThemeMode.values[_prefs.getInt(_kTheme)!]
            : ThemeMode.dark,
        _boardTheme = _prefs.getInt(_kBoard) ?? 0,
        _pieceSet = _prefs.getInt(_kPieces) ?? 0,
        _onboarded = _prefs.getBool(_kOnboarded) ?? false;

  static const _kName = 'profileName';
  static const _kIcon = 'profileIcon';
  static const _kTheme = 'themeMode';
  static const _kBoard = 'boardTheme';
  static const _kPieces = 'pieceSet';
  static const _kOnboarded = 'onboarded';

  static const List<String> avatarIcons = [
    '★', '☺', '♞', '◈', '☾', '✦', '☄', '✧', //
  ];

  final SharedPreferences _prefs;

  String _profileName;
  String _profileIcon;
  ThemeMode _themeMode;
  int _boardTheme;
  int _pieceSet;
  bool _onboarded;

  String get profileName => _profileName;
  String get profileIcon => _profileIcon;
  ThemeMode get themeMode => _themeMode;
  int get boardTheme => _boardTheme;
  int get pieceSet => _pieceSet;

  /// True once the intro + profile popup have been completed; they are
  /// then skipped on every later launch.
  bool get onboarded => _onboarded;

  set profileName(String v) {
    final name = v.trim();
    _profileName = name.isEmpty ? 'Player' : name;
    _prefs.setString(_kName, _profileName);
    notifyListeners();
  }

  set profileIcon(String v) {
    _profileIcon = v;
    _prefs.setString(_kIcon, v);
    notifyListeners();
  }

  set themeMode(ThemeMode v) {
    _themeMode = v;
    _prefs.setInt(_kTheme, v.index);
    notifyListeners();
  }

  set boardTheme(int v) {
    _boardTheme = v;
    _prefs.setInt(_kBoard, v);
    notifyListeners();
  }

  set pieceSet(int v) {
    _pieceSet = v;
    _prefs.setInt(_kPieces, v);
    notifyListeners();
  }

  void completeOnboarding() {
    _onboarded = true;
    _prefs.setBool(_kOnboarded, true);
    notifyListeners();
  }
}
