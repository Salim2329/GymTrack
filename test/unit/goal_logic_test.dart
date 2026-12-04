import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/goals/domain/entities/goal.dart';
import 'package:gymtrack/features/goals/domain/goal_logic.dart';
import 'package:gymtrack/features/history/domain/entities/exercise_result.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/progress/domain/entities/body_measurement.dart';

// Mercredi 18 novembre 2026 : la semaine a commencé le lundi 16.
final now = DateTime(2026, 11, 18, 12);

Goal goal(
  GoalType type, {
  double target = 10,
  DateTime? start,
  DateTime? deadline,
  double? startValue,
  GoalStatus status = GoalStatus.inProgress,
  String? exerciseId,
}) => Goal(
  id: 'g',
  title: 'Objectif',
  type: type,
  targetValue: target,
  unit: type.unit,
  startDate: start ?? DateTime(2026, 11, 1),
  deadline: deadline,
  startValue: startValue,
  status: status,
  exerciseId: exerciseId,
);

WorkoutSessionSummary session(
  DateTime date, {
  double volume = 1000,
  List<ExerciseResult> results = const [],
}) => WorkoutSessionSummary(
  id: date.toIso8601String(),
  name: 'Séance',
  startedAt: date,
  durationSeconds: 3600,
  totalVolumeKg: volume,
  results: results,
);

BodyMeasurement weight(DateTime date, double kg) => BodyMeasurement(
  id: '$date',
  recordedAt: date,
  values: {BodyMetric.weight: kg},
);

GoalProgress eval(
  Goal g, {
  List<WorkoutSessionSummary> sessions = const [],
  List<BodyMeasurement> measurements = const [],
}) => GoalLogic.evaluate(
  g,
  sessions: sessions,
  measurements: measurements,
  now: now,
);

ExerciseResult bench(List<(double, int)> sets) => ExerciseResult(
  exerciseId: 'bench',
  name: 'Développé couché',
  categoryId: 'chest',
  sets: [for (final s in sets) SetResult(weightKg: s.$1, reps: s.$2)],
);

void main() {
  group('séances par semaine', () {
    final sessions = [
      session(DateTime(2026, 11, 17)),
      session(DateTime(2026, 11, 16, 8)), // lundi : compte
      session(DateTime(2026, 11, 15, 23, 59)), // dimanche précédent : non
    ];

    test('compte les séances de la semaine en cours', () {
      final p = eval(
        goal(GoalType.sessionsPerWeek, target: 3),
        sessions: sessions,
      );
      expect(p.current, 2);
      expect(p.fraction, closeTo(2 / 3, 1e-9));
      expect(p.percent, 66); // arrondi vers le bas : 66,67 % → 66
      expect(p.reached, isFalse);
    });

    test('atteint, mais jamais terminé automatiquement (récurrent)', () {
      final g = goal(GoalType.sessionsPerWeek, target: 2);
      final p = eval(g, sessions: sessions);
      expect(p.reached, isTrue);
      expect(p.fraction, 1);
      expect(GoalLogic.shouldAutoComplete(g, p), isFalse);
    });
  });

  group('nombre total de séances', () {
    final sessions = [
      session(DateTime(2026, 11, 17)),
      session(DateTime(2026, 11, 5)),
      session(DateTime(2026, 10, 20)), // avant la date de début : non
    ];

    test('compte depuis la date de début', () {
      final p = eval(
        goal(GoalType.totalSessions, target: 4),
        sessions: sessions,
      );
      expect(p.current, 2);
      expect(p.fraction, 0.5);
      expect(p.percent, 50);
    });

    test('atteint : terminé automatiquement', () {
      final g = goal(GoalType.totalSessions, target: 2);
      final p = eval(g, sessions: sessions);
      expect(p.reached, isTrue);
      expect(GoalLogic.shouldAutoComplete(g, p), isTrue);
    });

    test('les séances après l\'échéance ne comptent pas', () {
      final p = eval(
        goal(
          GoalType.totalSessions,
          target: 2,
          deadline: DateTime(2026, 11, 10),
        ),
        sessions: sessions,
      );
      expect(p.current, 1); // seule la séance du 5 novembre
      expect(p.reached, isFalse);
      expect(p.overdue, isTrue); // échéance passée, cible non atteinte
    });

    test('le jour de l\'échéance compte encore', () {
      final p = eval(
        goal(
          GoalType.totalSessions,
          target: 1,
          deadline: DateTime(2026, 11, 17),
        ),
        sessions: [session(DateTime(2026, 11, 17, 21))],
      );
      expect(p.reached, isTrue);
      expect(p.overdue, isFalse);
    });
  });

  group('volume', () {
    test('cumul depuis la date de début', () {
      final p = eval(
        goal(GoalType.volume, target: 4000),
        sessions: [
          session(DateTime(2026, 11, 17), volume: 1500),
          session(DateTime(2026, 11, 5), volume: 500.5),
          session(DateTime(2026, 10, 1), volume: 9999), // avant le début
        ],
      );
      expect(p.current, 2000.5);
      expect(p.fraction, closeTo(2000.5 / 4000, 1e-9));
    });
  });

  group('charge et répétitions sur un exercice', () {
    final sessions = [
      session(
        DateTime(2026, 11, 17),
        results: [
          bench([(60, 10), (62.5, 8)]),
        ],
      ),
      session(
        DateTime(2026, 11, 8),
        results: [
          bench([(60, 12)]),
        ],
      ),
      // Avant la date de début : ignorée même avec une charge plus lourde.
      session(
        DateTime(2026, 10, 1),
        results: [
          bench([(100, 5)]),
        ],
      ),
    ];

    test('charge maximale depuis la date de début', () {
      final p = eval(
        goal(GoalType.exerciseWeight, target: 80, exerciseId: 'bench'),
        sessions: sessions,
      );
      expect(p.current, 62.5);
      expect(p.fraction, closeTo(62.5 / 80, 1e-9));
      expect(p.percent, 78); // 78,125 % → 78
      expect(p.reached, isFalse);
    });

    test('cible atteinte', () {
      final p = eval(
        goal(GoalType.exerciseWeight, target: 62.5, exerciseId: 'bench'),
        sessions: sessions,
      );
      expect(p.reached, isTrue);
      expect(p.percent, 100);
    });

    test('meilleur nombre de répétitions sur une série', () {
      final p = eval(
        goal(GoalType.exerciseReps, target: 15, exerciseId: 'bench'),
        sessions: sessions,
      );
      expect(p.current, 12);
      expect(p.fraction, 0.8);
    });

    test('un autre exercice ne compte pas', () {
      final p = eval(
        goal(GoalType.exerciseWeight, target: 80, exerciseId: 'squat'),
        sessions: sessions,
      );
      expect(p.current, 0);
      expect(p.fraction, 0);
    });
  });

  group('poids corporel', () {
    test('perte de poids : départ 80, cible 75, actuel 77,5 → 50 %', () {
      final p = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 80),
        measurements: [weight(DateTime(2026, 11, 17), 77.5)],
      );
      // (80 − 77,5) / (80 − 75) = 0,5
      expect(p.fraction, 0.5);
      expect(p.reached, isFalse);
    });

    test('perte de poids : cible dépassée = atteint, borné à 100 %', () {
      final p = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 80),
        measurements: [weight(DateTime(2026, 11, 17), 74)],
      );
      expect(p.reached, isTrue);
      expect(p.fraction, 1);
    });

    test('prise de poids : départ 70, cible 75, actuel 73 → 60 %', () {
      final p = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 70),
        measurements: [weight(DateTime(2026, 11, 17), 73)],
      );
      // (70 − 73) / (70 − 75) = 0,6
      expect(p.fraction, closeTo(0.6, 1e-9));
      expect(p.reached, isFalse);
    });

    test('poids qui s\'éloigne de la cible : 0 %, jamais négatif', () {
      final p = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 80),
        measurements: [weight(DateTime(2026, 11, 17), 82)],
      );
      expect(p.fraction, 0);
    });

    test('départ égal à la cible : pas de division par zéro', () {
      final reached = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 75),
        measurements: [weight(DateTime(2026, 11, 17), 75.02)],
      );
      expect(reached.fraction, 1);
      final missed = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 75),
        measurements: [weight(DateTime(2026, 11, 17), 77)],
      );
      expect(missed.fraction, 0);
    });

    test('aucune mesure : progression non calculable', () {
      final p = eval(goal(GoalType.bodyWeight, target: 75, startValue: 80));
      expect(p.current, isNull);
      expect(p.fraction, isNull);
      expect(p.percent, isNull);
      expect(p.reached, isFalse);
    });

    test('utilise la dernière mesure, pas la plus basse', () {
      final p = eval(
        goal(GoalType.bodyWeight, target: 75, startValue: 80),
        measurements: [
          weight(DateTime(2026, 11, 1), 74), // ancienne, plus basse
          weight(DateTime(2026, 11, 17), 79),
        ],
      );
      expect(p.current, 79);
      expect(p.reached, isFalse);
    });
  });

  group('garde-fous', () {
    test('cible à zéro : pas de division par zéro', () {
      final p = eval(
        goal(GoalType.totalSessions, target: 0),
        sessions: [session(DateTime(2026, 11, 17))],
      );
      expect(p.fraction, 0);
      expect(p.reached, isFalse);
    });

    test('un objectif annulé ou déjà atteint n\'est pas re-terminé', () {
      final cancelled = goal(
        GoalType.totalSessions,
        target: 1,
        status: GoalStatus.cancelled,
      );
      final done = goal(
        GoalType.totalSessions,
        target: 1,
        status: GoalStatus.completed,
      );
      final sessions = [session(DateTime(2026, 11, 17))];
      expect(
        GoalLogic.shouldAutoComplete(
          cancelled,
          eval(cancelled, sessions: sessions),
        ),
        isFalse,
      );
      expect(
        GoalLogic.shouldAutoComplete(done, eval(done, sessions: sessions)),
        isFalse,
      );
    });

    test('pas de séance : zéro, sans erreur', () {
      for (final type in GoalType.values) {
        final p = eval(
          goal(type, target: 5, startValue: 80, exerciseId: 'bench'),
        );
        expect(p.reached, isFalse, reason: type.value);
      }
    });

    test('échéance dépassée seulement si l\'objectif est en cours', () {
      final past = DateTime(2026, 11, 1);
      expect(
        eval(goal(GoalType.totalSessions, target: 5, deadline: past)).overdue,
        isTrue,
      );
      expect(
        eval(
          goal(
            GoalType.totalSessions,
            target: 5,
            deadline: past,
            status: GoalStatus.cancelled,
          ),
        ).overdue,
        isFalse,
      );
    });

    test('les types connus et leurs bornes', () {
      expect(GoalType.fromValue('body_weight'), GoalType.bodyWeight);
      expect(GoalType.fromValue('inconnu'), isNull);
      expect(GoalType.sessionsPerWeek.isRecurring, isTrue);
      expect(GoalType.exerciseWeight.needsExercise, isTrue);
      expect(GoalType.volume.needsExercise, isFalse);
    });
  });
}
