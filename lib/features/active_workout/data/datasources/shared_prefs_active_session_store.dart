import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/active_session_store.dart';

class SharedPrefsActiveSessionStore implements ActiveSessionStore {
  SharedPrefsActiveSessionStore(this._prefs);

  final SharedPreferencesAsync _prefs;

  String _key(String uid) => 'active_session_$uid';

  @override
  Future<String?> read(String uid) => _prefs.getString(_key(uid));

  @override
  Future<void> write(String uid, String json) =>
      _prefs.setString(_key(uid), json);

  @override
  Future<void> clear(String uid) => _prefs.remove(_key(uid));
}
