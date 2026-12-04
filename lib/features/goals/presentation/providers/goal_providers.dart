import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../progress/presentation/providers/progress_providers.dart';
import '../../data/datasources/goal_remote_data_source.dart';
import '../../data/repositories/goal_repository_impl.dart';
import '../../domain/entities/goal.dart';
import '../../domain/goal_logic.dart';
import '../../domain/repositories/goal_repository.dart';

final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) =>
      GoalRepositoryImpl(GoalRemoteDataSource(ref.watch(firestoreProvider))),
);

final goalsProvider = StreamProvider<List<Goal>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <Goal>[]);
  return ref.watch(goalRepositoryProvider).watchGoals(user.uid);
});

final goalEvaluationsProvider = Provider<AsyncValue<List<GoalEvaluation>>>((
  ref,
) {
  final goals = ref.watch(goalsProvider);
  final sessions = ref.watch(completedSessionsProvider);
  final measurements = ref.watch(measurementsProvider);

  final error = goals.asError ?? sessions.asError ?? measurements.asError;
  if (error != null) return AsyncError(error.error, error.stackTrace);
  if (!goals.hasValue || !sessions.hasValue || !measurements.hasValue) {
    return const AsyncLoading();
  }

  final now = DateTime.now();
  return AsyncData([
    for (final goal in goals.requireValue)
      GoalEvaluation(
        goal,
        GoalLogic.evaluate(
          goal,
          sessions: sessions.requireValue,
          measurements: measurements.requireValue,
          now: now,
        ),
      ),
  ]);
});

class GoalController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  GoalRepository get _repo => ref.read(goalRepositoryProvider);

  Future<bool> create(GoalDraft draft) =>
      _run((uid) => _repo.createGoal(uid: uid, draft: draft));

  Future<bool> edit(String goalId, GoalDraft draft) =>
      _run((uid) => _repo.updateGoal(uid: uid, goalId: goalId, draft: draft));

  Future<bool> setStatus(String goalId, GoalStatus status) =>
      _run((uid) => _repo.setStatus(uid: uid, goalId: goalId, status: status));

  Future<bool> delete(String goalId) =>
      _run((uid) => _repo.deleteGoal(uid: uid, goalId: goalId));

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

final goalControllerProvider = AsyncNotifierProvider<GoalController, void>(
  GoalController.new,
);
