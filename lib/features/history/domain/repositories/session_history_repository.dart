import '../entities/workout_session_summary.dart';

abstract interface class SessionHistoryRepository {
  /// Séances terminées de l'utilisateur, de la plus récente à la plus ancienne.
  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid);
}
