import '../../history/domain/entities/workout_session_summary.dart';

class DashboardStats {
  const DashboardStats({
    required this.sessionsThisWeek,
    required this.totalSessions,
    required this.durationThisWeek,
    required this.volumeThisWeekKg,
    required this.recentSessions,
  });

  /// La semaine commence le lundi à 00:00 (heure locale).
  factory DashboardStats.fromSessions(
    List<WorkoutSessionSummary> sessions, {
    required DateTime now,
  }) {
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - 1),
    );
    final thisWeek = sessions
        .where((s) => !s.startedAt.isBefore(weekStart))
        .toList();
    final sorted = [...sessions]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return DashboardStats(
      sessionsThisWeek: thisWeek.length,
      totalSessions: sessions.length,
      durationThisWeek: Duration(
        seconds: thisWeek.fold(0, (sum, s) => sum + s.durationSeconds),
      ),
      volumeThisWeekKg: thisWeek.fold(0.0, (sum, s) => sum + s.totalVolumeKg),
      recentSessions: sorted.take(3).toList(),
    );
  }

  final int sessionsThisWeek;
  final int totalSessions;
  final Duration durationThisWeek;
  final double volumeThisWeekKg;
  final List<WorkoutSessionSummary> recentSessions;

  bool get isEmpty => totalSessions == 0;
}
