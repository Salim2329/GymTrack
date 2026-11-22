import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/workout_plan_remote_data_source.dart';
import '../../data/repositories/workout_plan_repository_impl.dart';
import '../../domain/entities/workout_plan.dart';
import '../../domain/plan_logic.dart';
import '../../domain/repositories/workout_plan_repository.dart';

final workoutPlanRepositoryProvider = Provider<WorkoutPlanRepository>(
  (ref) => WorkoutPlanRepositoryImpl(
    WorkoutPlanRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final plansProvider = StreamProvider<List<WorkoutPlan>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <WorkoutPlan>[]);
  return ref.watch(workoutPlanRepositoryProvider).watchPlans(user.uid);
});

/// Null dans les données : le programme n'existe pas (ou plus).
final planByIdProvider = Provider.family<AsyncValue<WorkoutPlan?>, String>((
  ref,
  planId,
) {
  return ref
      .watch(plansProvider)
      .whenData((plans) => plans.where((p) => p.id == planId).firstOrNull);
});

final planExercisesProvider = StreamProvider.family<List<PlanExercise>, String>(
  (ref, planId) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return Stream.value(const <PlanExercise>[]);
    return ref
        .watch(workoutPlanRepositoryProvider)
        .watchPlanExercises(user.uid, planId);
  },
);

class WorkoutPlanController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  WorkoutPlanRepository get _repo => ref.read(workoutPlanRepositoryProvider);

  Future<bool> create(PlanDraft draft, List<PlanExercise> exercises) => _run(
    (uid) => _repo.createPlan(
      uid: uid,
      draft: draft,
      exercises: PlanLogic.renumber(exercises),
    ),
  );

  Future<bool> edit(
    String planId,
    PlanDraft draft,
    List<PlanExercise> exercises,
    Set<String> removedExerciseIds,
  ) => _run(
    (uid) => _repo.updatePlan(
      uid: uid,
      planId: planId,
      draft: draft,
      exercises: PlanLogic.renumber(exercises),
      removedExerciseIds: removedExerciseIds,
    ),
  );

  Future<bool> setArchived(String planId, bool archived) => _run(
    (uid) => _repo.setArchived(uid: uid, planId: planId, archived: archived),
  );

  Future<bool> delete(String planId) =>
      _run((uid) => _repo.deletePlan(uid: uid, planId: planId));

  Future<bool> _run(Future<void> Function(String uid) action) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      state = AsyncError(
        const AppException('Session expirée. Reconnecte-toi.'),
        StackTrace.current,
      );
      return false;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => action(user.uid));
    return !state.hasError;
  }
}

final workoutPlanControllerProvider =
    AsyncNotifierProvider<WorkoutPlanController, void>(
      WorkoutPlanController.new,
    );
