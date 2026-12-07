import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/providers/firebase_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/datasources/planned_session_remote_data_source.dart';
import '../../data/repositories/planned_session_repository_impl.dart';
import '../../domain/entities/planned_session.dart';
import '../../domain/repositories/planned_session_repository.dart';

final plannedSessionRepositoryProvider = Provider<PlannedSessionRepository>(
  (ref) => PlannedSessionRepositoryImpl(
    PlannedSessionRemoteDataSource(ref.watch(firestoreProvider)),
  ),
);

final plannedSessionsProvider = StreamProvider<List<PlannedSession>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const <PlannedSession>[]);
  return ref
      .watch(plannedSessionRepositoryProvider)
      .watchPlannedSessions(user.uid);
});

class PlannedSessionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  PlannedSessionRepository get _repo =>
      ref.read(plannedSessionRepositoryProvider);

  Future<bool> create(PlannedSessionDraft draft) =>
      _run((uid) => _repo.createPlannedSession(uid: uid, draft: draft));

  Future<bool> edit(String plannedId, PlannedSessionDraft draft) => _run(
    (uid) => _repo.updatePlannedSession(
      uid: uid,
      plannedId: plannedId,
      draft: draft,
    ),
  );

  Future<bool> delete(String plannedId) =>
      _run((uid) => _repo.deletePlannedSession(uid: uid, plannedId: plannedId));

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

final plannedSessionControllerProvider =
    AsyncNotifierProvider<PlannedSessionController, void>(
      PlannedSessionController.new,
    );
