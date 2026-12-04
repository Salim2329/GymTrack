import '../../domain/entities/goal.dart';
import '../../domain/repositories/goal_repository.dart';
import '../datasources/goal_remote_data_source.dart';

class GoalRepositoryImpl implements GoalRepository {
  GoalRepositoryImpl(this._dataSource);

  final GoalRemoteDataSource _dataSource;

  @override
  Stream<List<Goal>> watchGoals(String uid) => _dataSource.watchGoals(uid);

  @override
  Future<void> createGoal({required String uid, required GoalDraft draft}) =>
      _dataSource.createGoal(uid: uid, draft: draft);

  @override
  Future<void> updateGoal({
    required String uid,
    required String goalId,
    required GoalDraft draft,
  }) => _dataSource.updateGoal(uid: uid, goalId: goalId, draft: draft);

  @override
  Future<void> setStatus({
    required String uid,
    required String goalId,
    required GoalStatus status,
  }) => _dataSource.setStatus(uid: uid, goalId: goalId, status: status);

  @override
  Future<void> deleteGoal({required String uid, required String goalId}) =>
      _dataSource.deleteGoal(uid: uid, goalId: goalId);
}
