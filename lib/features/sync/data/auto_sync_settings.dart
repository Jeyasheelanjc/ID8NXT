import 'package:shared_preferences/shared_preferences.dart';

/// Stores whether pending logs should sync automatically.
abstract interface class AutoSyncSettings {
  /// Reads the saved preference. Auto sync is enabled by default.
  Future<bool> load();

  /// Persists the selected preference.
  Future<void> save(bool enabled);
}

/// SharedPreferences-backed app setting.
class SharedPreferencesAutoSyncSettings implements AutoSyncSettings {
  /// Creates the persistent sync setting store.
  const SharedPreferencesAutoSyncSettings();

  static const _key = 'auto_sync_enabled';

  @override
  Future<bool> load() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? true;

  @override
  Future<void> save(bool enabled) async {
    await (await SharedPreferences.getInstance()).setBool(_key, enabled);
  }
}
