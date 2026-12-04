import '../entities/goal.dart';

abstract interface class GoalRepository {
  Stream<List<Goal>> watchGoals(String uid);

  Future<void> createGoal({required String uid, required GoalDraft draft});

  /// Modifie le titre, la description, la cible et l'échéance.
  Future<void> updateGoal({
    required String uid,
    required String goalId,
    required GoalDraft draft,
  });

  Future<void> setStatus({
    required String uid,
    required String goalId,
    required GoalStatus status,
  });

  Future<void> deleteGoal({required String uid, required String goalId});
}
