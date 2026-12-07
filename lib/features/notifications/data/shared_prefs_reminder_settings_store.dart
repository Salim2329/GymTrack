import 'package:shared_preferences/shared_preferences.dart';

import '../domain/repositories/reminder_settings_store.dart';

class SharedPrefsReminderSettingsStore implements ReminderSettingsStore {
  SharedPrefsReminderSettingsStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  String _key(String uid) => 'reminder_settings_$uid';

  @override
  Future<String?> read(String uid) => _prefs.getString(_key(uid));

  @override
  Future<void> write(String uid, String json) =>
      _prefs.setString(_key(uid), json);
}
