import 'package:gymtrack/core/errors/app_exception.dart';
import 'package:gymtrack/features/active_workout/domain/entities/active_session.dart';
import 'package:gymtrack/features/active_workout/domain/entities/session_summary.dart';
import 'package:gymtrack/features/active_workout/domain/repositories/active_session_store.dart';
import 'package:gymtrack/features/active_workout/domain/repositories/workout_session_repository.dart';

class InMemoryActiveSessionStore implements ActiveSessionStore {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String uid) async => data[uid];

  @override
  Future<void> write(String uid, String json) async => data[uid] = json;

  @override
  Future<void> clear(String uid) async => data.remove(uid);
}

class FakeWorkoutSessionRepository implements WorkoutSessionRepository {
  final List<String> started = [];
  final List<String> cancelled = [];
  final List<SessionSummary> saved = [];
  bool failSave = false;

  @override
  Future<void> recordStart({
    required String uid,
    required ActiveSession session,
  }) async => started.add(session.id);

  @override
  Future<void> recordCancelled({
    required String uid,
    required String sessionId,
  }) async => cancelled.add(sessionId);

  @override
  Future<void> saveCompleted({
    required String uid,
    required ActiveSession session,
    required SessionSummary summary,
  }) async {
    if (failSave) throw const AppException('Pas de connexion.');
    saved.add(summary);
  }
}
