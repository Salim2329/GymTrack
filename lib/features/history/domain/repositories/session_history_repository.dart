import '../entities/history_filter.dart';
import '../entities/session_detail.dart';
import '../entities/sessions_page.dart';
import '../entities/workout_session_summary.dart';

abstract interface class SessionHistoryRepository {
  /// Flux de toutes les séances terminées (Dashboard).
  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid);

  /// Page de séances terminées, de la plus récente à la plus ancienne.
  Future<SessionsPage> fetchPage({
    required String uid,
    required HistoryFilter filter,
    required int pageSize,
    Object? cursor,
  });

  Future<SessionDetail?> fetchDetail({
    required String uid,
    required String sessionId,
  });

  /// Supprime la séance, ses exercices et ses séries.
  Future<void> deleteSession({required String uid, required String sessionId});
}
