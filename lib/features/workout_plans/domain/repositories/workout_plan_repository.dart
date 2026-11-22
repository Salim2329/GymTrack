import '../entities/workout_plan.dart';

abstract interface class WorkoutPlanRepository {
  Stream<List<WorkoutPlan>> watchPlans(String uid);

  Stream<List<PlanExercise>> watchPlanExercises(String uid, String planId);

  Future<void> createPlan({
    required String uid,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
  });

  Future<void> updatePlan({
    required String uid,
    required String planId,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
    required Set<String> removedExerciseIds,
  });

  Future<void> setArchived({
    required String uid,
    required String planId,
    required bool archived,
  });

  /// Supprime le programme et tous ses exercices.
  Future<void> deletePlan({required String uid, required String planId});
}
