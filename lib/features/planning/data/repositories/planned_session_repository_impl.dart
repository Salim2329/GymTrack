import '../../domain/entities/planned_session.dart';
import '../../domain/repositories/planned_session_repository.dart';
import '../datasources/planned_session_remote_data_source.dart';

class PlannedSessionRepositoryImpl implements PlannedSessionRepository {
  PlannedSessionRepositoryImpl(this._dataSource);

  final PlannedSessionRemoteDataSource _dataSource;

  @override
  Stream<List<PlannedSession>> watchPlannedSessions(String uid) =>
      _dataSource.watchPlannedSessions(uid);

  @override
  Future<void> createPlannedSession({
    required String uid,
    required PlannedSessionDraft draft,
  }) => _dataSource.createPlannedSession(uid: uid, draft: draft);

  @override
  Future<void> updatePlannedSession({
    required String uid,
    required String plannedId,
    required PlannedSessionDraft draft,
  }) => _dataSource.updatePlannedSession(
    uid: uid,
    plannedId: plannedId,
    draft: draft,
  );

  @override
  Future<void> deletePlannedSession({
    required String uid,
    required String plannedId,
  }) => _dataSource.deletePlannedSession(uid: uid, plannedId: plannedId);
}
