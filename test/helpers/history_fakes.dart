import 'package:gymtrack/core/errors/app_exception.dart';
import 'package:gymtrack/features/history/domain/entities/history_filter.dart';
import 'package:gymtrack/features/history/domain/entities/session_detail.dart';
import 'package:gymtrack/features/history/domain/entities/sessions_page.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/domain/repositories/session_history_repository.dart';

/// Dépôt en mémoire avec une vraie pagination (le curseur est un index).
class FakeSessionHistoryRepository implements SessionHistoryRepository {
  FakeSessionHistoryRepository(this.all);

  final List<WorkoutSessionSummary> all;
  int fetchCount = 0;
  bool failNext = false;
  final List<String> deleted = [];

  @override
  Stream<List<WorkoutSessionSummary>> watchCompletedSessions(String uid) =>
      Stream.value(all);

  @override
  Future<SessionsPage> fetchPage({
    required String uid,
    required HistoryFilter filter,
    required int pageSize,
    Object? cursor,
  }) async {
    fetchCount++;
    if (failNext) {
      failNext = false;
      throw const AppException('Pas de connexion.');
    }
    final filtered = all
        .where((s) => filter.planId == null || s.planId == filter.planId)
        .toList();
    final start = (cursor as int?) ?? 0;
    final end = start + pageSize;
    final slice = filtered.sublist(
      start,
      end > filtered.length ? filtered.length : end,
    );
    return SessionsPage(
      items: slice,
      hasMore: end < filtered.length,
      cursor: end,
    );
  }

  @override
  Future<SessionDetail?> fetchDetail({
    required String uid,
    required String sessionId,
  }) async => null;

  @override
  Future<void> deleteSession({
    required String uid,
    required String sessionId,
  }) async {
    deleted.add(sessionId);
    all.removeWhere((s) => s.id == sessionId);
  }
}

List<WorkoutSessionSummary> makeSessions(int count, {String? planId}) {
  final base = DateTime(2026, 11, 20);
  return [
    for (var i = 0; i < count; i++)
      WorkoutSessionSummary(
        id: 's$i',
        name: 'Séance $i',
        startedAt: base.subtract(Duration(days: i)),
        durationSeconds: 3600,
        totalVolumeKg: 1000,
        planId: i.isEven ? planId : null,
      ),
  ];
}
