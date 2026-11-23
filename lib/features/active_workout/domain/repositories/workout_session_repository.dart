import '../entities/active_session.dart';
import '../entities/session_summary.dart';

abstract interface class WorkoutSessionRepository {
  /// Crée le document de séance avec le statut `in_progress`.
  Future<void> recordStart({
    required String uid,
    required ActiveSession session,
  });

  Future<void> recordCancelled({
    required String uid,
    required String sessionId,
  });

  /// Enregistre atomiquement la séance, ses exercices et ses séries.
  Future<void> saveCompleted({
    required String uid,
    required ActiveSession session,
    required SessionSummary summary,
  });
}
