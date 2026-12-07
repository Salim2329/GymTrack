import '../../history/domain/entities/workout_session_summary.dart';
import 'entities/planned_session.dart';

abstract final class PlanningLogic {
  /// Minuit local du jour de [d] (utilise les champs année/mois/jour, donc
  /// fonctionne aussi avec les dates UTC fournies par le calendrier).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Réalisée : une séance terminée le même jour avec le même programme.
  /// Non réalisée : jour passé sans séance. À venir : sinon.
  static PlannedStatus statusOf(
    PlannedSession planned,
    List<WorkoutSessionSummary> sessions,
    DateTime now,
  ) {
    final done = sessions.any(
      (s) =>
          sameDay(s.startedAt, planned.scheduledAt) &&
          s.planId == planned.planId,
    );
    if (done) return PlannedStatus.done;
    return dateOnly(planned.scheduledAt).isBefore(dateOnly(now))
        ? PlannedStatus.missed
        : PlannedStatus.upcoming;
  }

  static Map<DateTime, List<T>> groupByDay<T>(
    Iterable<T> items,
    DateTime Function(T) dateOf,
  ) {
    final map = <DateTime, List<T>>{};
    for (final item in items) {
      (map[dateOnly(dateOf(item))] ??= []).add(item);
    }
    return map;
  }
}
