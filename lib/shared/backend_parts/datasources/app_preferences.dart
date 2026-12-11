
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._();

  static final AppPreferences instance = AppPreferences._();

  SharedPreferences? _prefs;

  // Initialize once when the app starts
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Save any supported data type
  Future<bool> save<T>(String key, T value) async {
    final prefs = _getPrefs();

    if (value is String) return prefs.setString(key, value);
    if (value is int) return prefs.setInt(key, value);
    if (value is double) return prefs.setDouble(key, value);
    if (value is bool) return prefs.setBool(key, value);
    if (value is List<String>) return prefs.setStringList(key, value);

    throw ArgumentError('Unsupported data type: ${T.toString()}');
  }

  // Get data with an optional default value
  T? get<T>(String key, {T? defaultValue}) {
    final prefs = _getPrefs();

    if (T == String) return prefs.getString(key) as T? ?? defaultValue;
    if (T == int) return prefs.getInt(key) as T? ?? defaultValue;
    if (T == double) return prefs.getDouble(key) as T? ?? defaultValue;
    if (T == bool) return prefs.getBool(key) as T? ?? defaultValue;
    if (T == List<String>) {
      return prefs.getStringList(key) as T? ?? defaultValue;
    }

    throw ArgumentError('Unsupported data type: ${T.toString()}');
  }

  // Check key existence
  bool contains(String key) => _getPrefs().containsKey(key);

  // Remove specific key
  Future<bool> remove(String key) => _getPrefs().remove(key);

  // Clear all stored preferences
  Future<bool> clear() => _getPrefs().clear();

  SharedPreferences _getPrefs() {
    if (_prefs == null) {
      throw StateError('AppPreferences.init() must be called first.');
    }
    return _prefs!;
  }
}
