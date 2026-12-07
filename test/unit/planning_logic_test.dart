import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/planning/domain/entities/planned_session.dart';
import 'package:gymtrack/features/planning/domain/planning_logic.dart';

// Mercredi 2 décembre 2026, 10 h.
final now = DateTime(2026, 12, 2, 10);

PlannedSession planned(DateTime at, {String planId = 'p1'}) =>
    PlannedSession(id: 'x', planId: planId, planName: 'Push', scheduledAt: at);

WorkoutSessionSummary done(DateTime at, {String? planId}) =>
    WorkoutSessionSummary(
      id: 's',
      name: 'Push',
      startedAt: at,
      durationSeconds: 3600,
      totalVolumeKg: 1000,
      planId: planId,
    );

void main() {
  group('statut d\'une séance planifiée', () {
    test('à venir : jour futur', () {
      expect(
        PlanningLogic.statusOf(
          planned(DateTime(2026, 12, 3, 18)),
          const [],
          now,
        ),
        PlannedStatus.upcoming,
      );
    });

    test('à venir : plus tard aujourd\'hui', () {
      expect(
        PlanningLogic.statusOf(
          planned(DateTime(2026, 12, 2, 18)),
          const [],
          now,
        ),
        PlannedStatus.upcoming,
      );
    });

    test('non réalisée : jour passé sans séance', () {
      expect(
        PlanningLogic.statusOf(
          planned(DateTime(2026, 12, 1, 18)),
          const [],
          now,
        ),
        PlannedStatus.missed,
      );
    });

    test('réalisée : séance terminée le même jour avec le même programme', () {
      final status = PlanningLogic.statusOf(
        planned(DateTime(2026, 12, 1, 18)),
        [done(DateTime(2026, 12, 1, 9), planId: 'p1')],
        now,
      );
      expect(status, PlannedStatus.done);
    });

    test('réalisée dès aujourd\'hui, même avant l\'heure prévue', () {
      final status = PlanningLogic.statusOf(
        planned(DateTime(2026, 12, 2, 18)),
        [done(DateTime(2026, 12, 2, 8), planId: 'p1')],
        now,
      );
      expect(status, PlannedStatus.done);
    });

    test('un autre programme le même jour ne compte pas', () {
      final status = PlanningLogic.statusOf(
        planned(DateTime(2026, 12, 1, 18)),
        [done(DateTime(2026, 12, 1, 9), planId: 'p2')],
        now,
      );
      expect(status, PlannedStatus.missed);
    });

    test('le même programme un autre jour ne compte pas', () {
      final status = PlanningLogic.statusOf(
        planned(DateTime(2026, 12, 1, 18)),
        [done(DateTime(2026, 11, 30, 9), planId: 'p1')],
        now,
      );
      expect(status, PlannedStatus.missed);
    });

    test(
      'une séance libre (sans programme) ne valide pas une séance planifiée',
      () {
        final status = PlanningLogic.statusOf(
          planned(DateTime(2026, 12, 1, 18)),
          [done(DateTime(2026, 12, 1, 9))],
          now,
        );
        expect(status, PlannedStatus.missed);
      },
    );
  });

  group('jours', () {
    test('groupByDay regroupe par jour local', () {
      final groups = PlanningLogic.groupByDay<DateTime>([
        DateTime(2026, 12, 1, 8),
        DateTime(2026, 12, 1, 20),
        DateTime(2026, 12, 2, 7),
      ], (d) => d);

      expect(groups.keys, hasLength(2));
      expect(groups[DateTime(2026, 12, 1)], hasLength(2));
      expect(groups[DateTime(2026, 12, 2)], hasLength(1));
    });

    test('sameDay accepte les dates UTC du calendrier', () {
      expect(
        PlanningLogic.sameDay(
          DateTime.utc(2026, 12, 2),
          DateTime(2026, 12, 2, 15),
        ),
        isTrue,
      );
      expect(
        PlanningLogic.sameDay(DateTime.utc(2026, 12, 2), DateTime(2026, 12, 3)),
        isFalse,
      );
    });

    test('dateOnly ramène à minuit local', () {
      expect(
        PlanningLogic.dateOnly(DateTime.utc(2026, 12, 2)),
        DateTime(2026, 12, 2),
      );
    });
  });
}
