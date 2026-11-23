abstract interface class ActiveSessionStore {
  Future<String?> read(String uid);
  Future<void> write(String uid, String json);
  Future<void> clear(String uid);
}
