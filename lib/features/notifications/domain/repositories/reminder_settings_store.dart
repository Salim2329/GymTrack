abstract interface class ReminderSettingsStore {
  Future<String?> read(String uid);
  Future<void> write(String uid, String json);
}
