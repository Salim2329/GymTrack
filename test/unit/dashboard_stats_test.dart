import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/dashboard/domain/dashboard_stats.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';

WorkoutSessionSummary session(
  String id,
  DateTime startedAt, {
  int seconds = 3600,
  double volume = 1000,
}) => WorkoutSessionSummary(
  id: id,
  name: 'Séance $id',
  startedAt: startedAt,
  durationSeconds: seconds,
  totalVolumeKg: volume,
);

void main() {
  // Mercredi 18 novembre 2026 : la semaine a commencé le lundi 16.
  final now = DateTime(2026, 11, 18, 12);

  test('aucune séance : statistiques à zéro et état vide', () {
    final stats = DashboardStats.fromSessions(const [], now: now);

    expect(stats.isEmpty, isTrue);
    expect(stats.sessionsThisWeek, 0);
    expect(stats.durationThisWeek, Duration.zero);
    expect(stats.volumeThisWeekKg, 0);
    expect(stats.recentSessions, isEmpty);
  });

  test('la semaine commence le lundi à 00:00', () {
    final stats = DashboardStats.fromSessions([
      session('lundi', DateTime(2026, 11, 16, 0, 0)),
      session('mercredi', DateTime(2026, 11, 18, 9)),
      session('dimanche-precedent', DateTime(2026, 11, 15, 23, 59)),
    ], now: now);

    expect(stats.totalSessions, 3);
    expect(stats.sessionsThisWeek, 2);
  });

  test('durée et volume ne comptent que la semaine courante', () {
    final stats = DashboardStats.fromSessions([
      session('a', DateTime(2026, 11, 17), seconds: 1800, volume: 500),
      session('b', DateTime(2026, 11, 18), seconds: 1200, volume: 250.5),
      session('ancienne', DateTime(2026, 11, 1), seconds: 9999, volume: 9999),
    ], now: now);

    expect(stats.durationThisWeek, const Duration(seconds: 3000));
    expect(stats.volumeThisWeekKg, 750.5);
  });

  test('les dernières séances sont triées, limitées à 3', () {
    final stats = DashboardStats.fromSessions([
      session('1', DateTime(2026, 11, 1)),
      session('4', DateTime(2026, 11, 4)),
      session('2', DateTime(2026, 11, 2)),
      session('3', DateTime(2026, 11, 3)),
    ], now: now);

    expect(stats.recentSessions.map((s) => s.id), ['4', '3', '2']);
  });
}
