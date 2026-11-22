import '../../domain/entities/workout_plan.dart';
import '../../domain/repositories/workout_plan_repository.dart';
import '../datasources/workout_plan_remote_data_source.dart';

class WorkoutPlanRepositoryImpl implements WorkoutPlanRepository {
  WorkoutPlanRepositoryImpl(this._dataSource);

  final WorkoutPlanRemoteDataSource _dataSource;

  @override
  Stream<List<WorkoutPlan>> watchPlans(String uid) =>
      _dataSource.watchPlans(uid);

  @override
  Stream<List<PlanExercise>> watchPlanExercises(String uid, String planId) =>
      _dataSource.watchPlanExercises(uid, planId);

  @override
  Future<void> createPlan({
    required String uid,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
  }) => _dataSource.createPlan(uid: uid, draft: draft, exercises: exercises);

  @override
  Future<void> updatePlan({
    required String uid,
    required String planId,
    required PlanDraft draft,
    required List<PlanExercise> exercises,
    required Set<String> removedExerciseIds,
  }) => _dataSource.updatePlan(
    uid: uid,
    planId: planId,
    draft: draft,
    exercises: exercises,
    removedExerciseIds: removedExerciseIds,
  );

  @override
  Future<void> setArchived({
    required String uid,
    required String planId,
    required bool archived,
  }) => _dataSource.setArchived(uid: uid, planId: planId, archived: archived);

  @override
  Future<void> deletePlan({required String uid, required String planId}) =>
      _dataSource.deletePlan(uid: uid, planId: planId);
}
