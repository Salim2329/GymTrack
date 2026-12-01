import 'entities/active_session.dart';
import 'entities/session_summary.dart';

typedef SetResultRecord = ({double weightKg, int reps});

typedef ExerciseResultRecord = ({
  String exerciseId,
  String name,
  String categoryId,
  List<SetResultRecord> sets,
});

abstract final class SessionLogic {
  /// Volume d'une série : poids × répétitions, uniquement si validée.
  static double setVolume(SetEntry set) =>
      set.isCompleted ? set.weightKg * set.reps : 0;

  static double exerciseVolume(SessionExercise exercise) =>
      exercise.sets.fold(0.0, (sum, s) => sum + setVolume(s));

  static double sessionVolume(ActiveSession session) =>
      session.exercises.fold(0.0, (sum, e) => sum + exerciseVolume(e));

  static int completedSets(ActiveSession session) => session.exercises.fold(
    0,
    (sum, e) => sum + e.sets.where((s) => s.isCompleted).length,
  );

  static int totalSets(ActiveSession session) =>
      session.exercises.fold(0, (sum, e) => sum + e.sets.length);

  /// Une série se valide avec un poids ≥ 0 et au moins 1 répétition.
  static bool canValidate(SetEntry set) => set.weightKg >= 0 && set.reps >= 1;

  /// Temps actif écoulé : les pauses ne comptent pas.
  static Duration elapsed(ActiveSession session, DateTime now) {
    final end = session.pausedAt ?? now;
    final total = end.difference(session.startedAt) - session.accumulatedPause;
    return total.isNegative ? Duration.zero : total;
  }

  static ActiveSession pause(ActiveSession session, DateTime now) {
    _require(session, SessionStatus.paused);
    return session.copyWith(status: SessionStatus.paused, pausedAt: now);
  }

  static ActiveSession resume(ActiveSession session, DateTime now) {
    _require(session, SessionStatus.inProgress);
    final pausedAt = session.pausedAt;
    final pausedFor = pausedAt == null
        ? Duration.zero
        : now.difference(pausedAt);
    return session.copyWith(
      status: SessionStatus.inProgress,
      pausedAt: null,
      accumulatedPause: session.accumulatedPause + pausedFor,
    );
  }

  /// Temps de repos restant (null : aucun repos actif ; zéro : terminé).
  static Duration? restRemaining(ActiveSession session, DateTime now) {
    final end = session.restEndsAt;
    if (end == null) return null;
    final remaining = end.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  static ActiveSession startRest(
    ActiveSession session,
    int seconds,
    DateTime now,
  ) => session.copyWith(restEndsAt: now.add(Duration(seconds: seconds)));

  static ActiveSession adjustRest(
    ActiveSession session,
    int deltaSeconds,
    DateTime now,
  ) {
    final end = session.restEndsAt;
    if (end == null) return session;
    final next = end.add(Duration(seconds: deltaSeconds));
    return session.copyWith(restEndsAt: next.isAfter(now) ? next : null);
  }

  static ActiveSession skipRest(ActiveSession session) =>
      session.copyWith(restEndsAt: null);

  /// Calcule le résultat final. Lève [StateError] si la séance est déjà
  /// terminée ou abandonnée.
  static SessionSummary summarize(ActiveSession session, DateTime finishedAt) {
    _require(session, SessionStatus.completed);
    return SessionSummary(
      sessionId: session.id,
      name: session.name,
      startedAt: session.startedAt,
      finishedAt: finishedAt,
      duration: elapsed(session, finishedAt),
      totalVolumeKg: sessionVolume(session),
      completedSets: completedSets(session),
      totalSets: totalSets(session),
      exercises: [
        for (final e in session.exercises)
          ExerciseSummary(
            name: e.name,
            completedSets: e.sets.where((s) => s.isCompleted).length,
            totalSets: e.sets.length,
            volumeKg: exerciseVolume(e),
          ),
      ],
    );
  }

  static void _require(ActiveSession session, SessionStatus next) {
    if (!session.status.canTransitionTo(next)) {
      throw StateError(
        'Transition impossible : ${session.status.value} → ${next.value}',
      );
    }
  }

  /// Séries validées par exercice (les exercices sans série validée sont omis).
  static List<ExerciseResultRecord> completedResults(ActiveSession session) {
    return [
      for (final e in session.exercises)
        if (e.sets.any((s) => s.isCompleted))
          (
            exerciseId: e.exerciseId,
            name: e.name,
            categoryId: e.categoryId,
            sets: [
              for (final s in e.sets)
                if (s.isCompleted) (weightKg: s.weightKg, reps: s.reps),
            ],
          ),
    ];
  }
}
