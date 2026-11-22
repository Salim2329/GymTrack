import 'entities/workout_plan.dart';

abstract final class PlanLogic {
  /// Renumérote les exercices de 1 à n, dans l'ordre de la liste.
  static List<PlanExercise> renumber(List<PlanExercise> items) => [
    for (var i = 0; i < items.length; i++) items[i].copyWith(order: i + 1),
  ];

  /// Identifiants présents à l'origine et absents de la liste actuelle.
  static Set<String> removedIds({
    required Iterable<String> originalIds,
    required Iterable<PlanExercise> current,
  }) {
    final kept = {
      for (final item in current)
        if (item.id != null) item.id!,
    };
    return originalIds.toSet().difference(kept);
  }

  /// Programmes actifs d'abord, puis du plus récemment modifié au plus ancien.
  static List<WorkoutPlan> sortForDisplay(
    List<WorkoutPlan> plans, {
    DateTime? now,
  }) {
    final fallback = now ?? DateTime.now();
    DateTime stamp(WorkoutPlan p) => p.updatedAt ?? p.createdAt ?? fallback;
    return [...plans]..sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      return stamp(b).compareTo(stamp(a));
    });
  }
}
