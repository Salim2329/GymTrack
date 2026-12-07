import '../entities/planned_session.dart';

abstract interface class PlannedSessionRepository {
  /// De la plus proche à la plus lointaine.
  Stream<List<PlannedSession>> watchPlannedSessions(String uid);

  Future<void> createPlannedSession({
    required String uid,
    required PlannedSessionDraft draft,
  });

  Future<void> updatePlannedSession({
    required String uid,
    required String plannedId,
    required PlannedSessionDraft draft,
  });

  Future<void> deletePlannedSession({
    required String uid,
    required String plannedId,
  });
}
