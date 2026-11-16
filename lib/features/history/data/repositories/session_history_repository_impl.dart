import '../../domain/entities/workout_session_summary.dart';
import '../../domain/repositories/session_history_repository.dart';
import '../datasources/session_history_remote_data_source.dart';

class SessionHistoryRepositoryImpl implements SessionHistoryRepository {
  SessionHistoryRepositoryImpl(this._dataSource);

  final SessionHistoryRemoteDataSource _dataSource;

  @override
  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid) =>
      _dataSource.watchCompletedSessions(uid);
}
