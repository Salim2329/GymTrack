import '../../domain/entities/active_session.dart';
import '../../domain/entities/session_summary.dart';
import '../../domain/repositories/workout_session_repository.dart';
import '../datasources/workout_session_remote_data_source.dart';

class WorkoutSessionRepositoryImpl implements WorkoutSessionRepository {
  WorkoutSessionRepositoryImpl(this._dataSource);

  final WorkoutSessionRemoteDataSource _dataSource;

  @override
  Future<void> recordStart({
    required String uid,
    required ActiveSession session,
  }) => _dataSource.recordStart(uid: uid, session: session);

  @override
  Future<void> recordCancelled({
    required String uid,
    required String sessionId,
  }) => _dataSource.recordCancelled(uid: uid, sessionId: sessionId);

  @override
  Future<void> saveCompleted({
    required String uid,
    required ActiveSession session,
    required SessionSummary summary,
  }) => _dataSource.saveCompleted(uid: uid, session: session, summary: summary);
}
