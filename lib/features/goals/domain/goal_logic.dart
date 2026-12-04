import '../../history/domain/entities/workout_session_summary.dart';
import '../../progress/domain/entities/body_measurement.dart';
import '../../progress/domain/progress_logic.dart';
import '../../statistics/domain/stats_logic.dart';
import 'entities/goal.dart';

abstract final class GoalLogic {
  static GoalProgress evaluate(
    Goal goal, {
    required List<WorkoutSessionSummary> sessions,
    required List<BodyMeasurement> measurements,
    required DateTime now,
  }) {
    // Fin de fenêtre (exclusive) : lendemain de l'échéance, à minuit.
    final deadline = goal.deadline;
    final windowEnd = deadline == null
        ? null
        : DateTime(deadline.year, deadline.month, deadline.day + 1);
    bool inWindow(DateTime d) =>
        !d.isBefore(goal.startDate) &&
        (windowEnd == null || d.isBefore(windowEnd));

    final target = goal.targetValue;
    double? current;

    switch (goal.type) {
      case GoalType.sessionsPerWeek:
        final from = StatsLogic.weekStart(now);
        final to = DateTime(from.year, from.month, from.day + 7);
        current = sessions
            .where(
              (s) => !s.startedAt.isBefore(from) && s.startedAt.isBefore(to),
            )
            .length
            .toDouble();
      case GoalType.totalSessions:
        current = sessions
            .where((s) => inWindow(s.startedAt))
            .length
            .toDouble();
      case GoalType.volume:
        current = sessions
            .where((s) => inWindow(s.startedAt))
            .fold<double>(0.0, (sum, s) => sum + s.totalVolumeKg);
      case GoalType.exerciseWeight:
        current = _bestSet(sessions, goal, inWindow, (set) => set.weightKg);
      case GoalType.exerciseReps:
        current = _bestSet(
          sessions,
          goal,
          inWindow,
          (set) => set.reps.toDouble(),
        );
      case GoalType.bodyWeight:
        current = ProgressLogic.latestValue(measurements, BodyMetric.weight);
    }

    double? fraction;
    var reached = false;

    if (goal.type == GoalType.bodyWeight) {
      final start = goal.startValue;
      if (current != null && start != null) {
        if (start == target) {
          // Maintien : atteint tant que le poids reste à la cible (±50 g).
          reached = (current - target).abs() < 0.05;
          fraction = reached ? 1.0 : 0.0;
        } else {
          // Perte (départ > cible) ou prise (départ < cible) de poids.
          reached = start > target ? current <= target : current >= target;
          fraction = ((start - current) / (start - target))
              .clamp(0.0, 1.0)
              .toDouble();
        }
      }
    } else {
      final value = current ?? 0;
      reached = target > 0 && value >= target;
      fraction = target > 0 ? (value / target).clamp(0.0, 1.0).toDouble() : 0.0;
    }

    final overdue =
        goal.status == GoalStatus.inProgress &&
        windowEnd != null &&
        !reached &&
        !now.isBefore(windowEnd);

    return GoalProgress(
      current: current,
      target: target,
      fraction: fraction,
      reached: reached,
      overdue: overdue,
    );
  }

  /// Un objectif en cours, non récurrent, dont la cible est atteinte doit
  /// passer à « atteint ».
  static bool shouldAutoComplete(Goal goal, GoalProgress progress) =>
      goal.status == GoalStatus.inProgress &&
      !goal.type.isRecurring &&
      progress.reached;

  static double _bestSet(
    List<WorkoutSessionSummary> sessions,
    Goal goal,
    bool Function(DateTime) inWindow,
    double Function(dynamic set) selector,
  ) {
    var best = 0.0;
    for (final s in sessions) {
      if (!inWindow(s.startedAt)) continue;
      for (final result in s.results) {
        if (result.exerciseId != goal.exerciseId) continue;
        for (final set in result.sets) {
          final value = selector(set);
          if (value > best) best = value;
        }
      }
    }
    return best;
  }
}
