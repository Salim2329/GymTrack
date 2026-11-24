import '../../domain/entities/history_filter.dart';
import '../../domain/entities/session_detail.dart';
import '../../domain/entities/sessions_page.dart';
import '../../domain/entities/workout_session_summary.dart';
import '../../domain/repositories/session_history_repository.dart';
import '../datasources/session_history_remote_data_source.dart';

class SessionHistoryRepositoryImpl implements SessionHistoryRepository {
  SessionHistoryRepositoryImpl(this._dataSource);

  final SessionHistoryRemoteDataSource _dataSource;

  @override
  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid) =>
      _dataSource.watchCompletedSessions(uid);

  @override
  Future<SessionsPage> fetchPage({
    required String uid,
    required HistoryFilter filter,
    required int pageSize,
    Object? cursor,
  }) => _dataSource.fetchPage(
    uid: uid,
    filter: filter,
    pageSize: pageSize,
    cursor: cursor,
  );

  @override
  Future<SessionDetail?> fetchDetail({
    required String uid,
    required String sessionId,
  }) => _dataSource.fetchDetail(uid: uid, sessionId: sessionId);

  @override
  Future<void> deleteSession({
    required String uid,
    required String sessionId,
  }) => _dataSource.deleteSession(uid: uid, sessionId: sessionId);
}
