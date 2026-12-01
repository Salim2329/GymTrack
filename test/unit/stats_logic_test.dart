import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/history/domain/entities/exercise_result.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/statistics/domain/stats_logic.dart';

WorkoutSessionSummary session(
  String id,
  DateTime date, {
  int seconds = 3600,
  double volume = 1000,
  List<ExerciseResult> results = const [],
}) => WorkoutSessionSummary(
  id: id,
  name: 'Séance $id',
  startedAt: date,
  durationSeconds: seconds,
  totalVolumeKg: volume,
  results: results,
);

ExerciseResult bench(
  List<(double, int)> sets, {
  String name = 'Développé couché',
}) => ExerciseResult(
  exerciseId: 'bench',
  name: name,
  categoryId: 'chest',
  sets: [for (final s in sets) SetResult(weightKg: s.$1, reps: s.$2)],
);

void main() {
  // Mercredi 18 novembre 2026 : la semaine a commencé le lundi 16.
  final now = DateTime(2026, 11, 18, 12);

  group('overview', () {
    final sessions = [
      session('s1', DateTime(2026, 11, 17, 10), seconds: 3600, volume: 1000),
      session('s2', DateTime(2026, 11, 16, 8), seconds: 1800, volume: 500),
      session('s3', DateTime(2026, 11, 2, 9), seconds: 2400, volume: 700),
      session('s4', DateTime(2026, 10, 20, 9), seconds: 3000, volume: 800),
    ];

    test('totaux', () {
      final o = StatsLogic.overview(sessions, now);
      expect(o.totalSessions, 4);
      expect(o.sessionsThisWeek, 2); // 17 et 16 novembre
      expect(o.sessionsThisMonth, 3); // novembre : s1, s2, s3
      // 3600 + 1800 + 2400 + 3000 = 10 800 s = 3 h
      expect(o.totalDuration, const Duration(hours: 3));
      // 10 800 / 4 = 2 700 s
      expect(o.averageDuration, const Duration(seconds: 2700));
      expect(o.totalVolumeKg, 3000);
    });

    test('aucune séance : zéros, sans division par zéro', () {
      final o = StatsLogic.overview(const [], now);
      expect(o.totalSessions, 0);
      expect(o.averageDuration, Duration.zero);
      expect(o.totalVolumeKg, 0);
    });

    test('lundi 00:00 compte pour la semaine, dimanche 23:59 non', () {
      final o = StatsLogic.overview([
        session('lundi', DateTime(2026, 11, 16)),
        session('dimanche', DateTime(2026, 11, 15, 23, 59)),
      ], now);
      expect(o.sessionsThisWeek, 1);
    });
  });

  group('weeklyBuckets', () {
    final sessions = [
      session('s1', DateTime(2026, 11, 17), volume: 1000, seconds: 3600),
      session('s2', DateTime(2026, 11, 16), volume: 500, seconds: 1800),
      session('s3', DateTime(2026, 11, 2), volume: 700, seconds: 2400),
      session('s4', DateTime(2026, 10, 20), volume: 800), // hors des 4 semaines
    ];

    test('4 semaines, de la plus ancienne à la plus récente', () {
      final buckets = StatsLogic.weeklyBuckets(sessions, weeks: 4, now: now);
      expect(buckets.map((b) => b.start), [
        DateTime(2026, 10, 26),
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 9),
        DateTime(2026, 11, 16),
      ]);
      expect(buckets.map((b) => b.sessions), [0, 1, 0, 2]);
      expect(buckets.map((b) => b.volumeKg), [0, 700, 0, 1500]);
      expect(buckets.last.durationSeconds, 5400);
    });

    test('moyenne par semaine, semaines vides comprises', () {
      final buckets = StatsLogic.weeklyBuckets(sessions, weeks: 4, now: now);
      // (0 + 1 + 0 + 2) / 4 = 0,75
      expect(StatsLogic.averagePerWeek(buckets), 0.75);
      expect(StatsLogic.averagePerWeek(const []), 0);
    });

    test('changement de mois et d\'année', () {
      final buckets = StatsLogic.weeklyBuckets(
        [session('x', DateTime(2025, 12, 30))],
        weeks: 3,
        now: DateTime(2026, 1, 8), // jeudi ; semaine du lundi 5 janvier
      );
      expect(buckets.map((b) => b.start), [
        DateTime(2025, 12, 22),
        DateTime(2025, 12, 29),
        DateTime(2026, 1, 5),
      ]);
      expect(buckets.map((b) => b.sessions), [
        0,
        1,
        0,
      ]); // 30/12 : semaine du 29/12
    });
  });

  group('répartition par groupe musculaire', () {
    final sessions = [
      session(
        'a',
        DateTime(2026, 11, 17),
        results: [
          bench([(60, 10), (60, 8)]), // 2 séries pectoraux
          const ExerciseResult(
            exerciseId: 'row',
            name: 'Rowing',
            categoryId: 'back',
            sets: [SetResult(weightKg: 50, reps: 10)],
          ),
        ],
      ),
      session(
        'b',
        DateTime(2026, 10, 1),
        results: [
          bench([(60, 10)]),
        ],
      ),
      session('ancienne', DateTime(2026, 11, 16)), // sans résultats
    ];

    test('compte les séries validées par catégorie', () {
      expect(StatsLogic.muscleDistribution(sessions), {'chest': 3, 'back': 1});
    });

    test('respecte la période', () {
      expect(
        StatsLogic.muscleDistribution(sessions, since: DateTime(2026, 11, 1)),
        {'chest': 2, 'back': 1},
      );
    });

    test('ignore les exercices sans catégorie', () {
      final result = StatsLogic.muscleDistribution([
        session(
          'x',
          DateTime(2026, 11, 1),
          results: const [
            ExerciseResult(
              exerciseId: 'e',
              name: 'Inconnu',
              categoryId: '',
              sets: [SetResult(weightKg: 10, reps: 10)],
            ),
          ],
        ),
      ]);
      expect(result, isEmpty);
    });
  });

  group('exercices, séries et records', () {
    // Séances de développé couché (poids en kg × répétitions) :
    //  A  1er nov. : 60×10, 60×8   → volume 600 + 480 = 1 080
    //  B  8 nov.   : 62,5×8, 60×12 → volume 500 + 720 = 1 220
    //  C 15 nov.   : 62,5×10       → volume 625
    final sessions = [
      session(
        'C',
        DateTime(2026, 11, 15),
        results: [
          bench([(62.5, 10)]),
        ],
      ),
      session(
        'B',
        DateTime(2026, 11, 8),
        results: [
          bench([(62.5, 8), (60, 12)]),
        ],
      ),
      session(
        'A',
        DateTime(2026, 11, 1),
        results: [
          bench([(60, 10), (60, 8)]),
        ],
      ),
    ];

    test('liste des exercices avec le nombre de séances', () {
      final options = StatsLogic.exerciseOptions(sessions);
      expect(options, hasLength(1));
      expect(options.first.id, 'bench');
      expect(options.first.sessionCount, 3);
    });

    test('le nom le plus récent est utilisé', () {
      final renamed = [
        session(
          'new',
          DateTime(2026, 11, 20),
          results: [
            bench([(60, 5)], name: 'Bench press'),
          ],
        ),
        ...sessions,
      ];
      expect(StatsLogic.exerciseOptions(renamed).first.name, 'Bench press');
      expect(StatsLogic.recordsFor(renamed, 'bench')!.name, 'Bench press');
    });

    test('charge maximale par séance, du plus ancien au plus récent', () {
      final series = StatsLogic.maxWeightSeries(sessions, 'bench');
      expect(series.map((p) => p.value), [60, 62.5, 62.5]);
      expect(series.first.date, DateTime(2026, 11, 1));
    });

    test('charge maximale : à charge égale, plus de répétitions', () {
      final records = StatsLogic.recordsFor(sessions, 'bench')!;
      // 62,5 est la charge max ; 10 répétitions (15 nov.) battent 8 (8 nov.).
      expect(records.maxWeight!.weightKg, 62.5);
      expect(records.maxWeight!.reps, 10);
      expect(records.maxWeight!.date, DateTime(2026, 11, 15));
    });

    test(
      'meilleures répétitions par charge, de la plus lourde à la plus légère',
      () {
        final byWeight = StatsLogic.recordsFor(
          sessions,
          'bench',
        )!.bestRepsByWeight;
        expect(byWeight.map((r) => r.weightKg), [62.5, 60]);
        expect(byWeight.map((r) => r.reps), [10, 12]);
        expect(byWeight.last.date, DateTime(2026, 11, 8)); // 60×12
      },
    );

    test('volume maximal sur une séance', () {
      final volume = StatsLogic.recordsFor(
        sessions,
        'bench',
      )!.maxSessionVolume!;
      expect(volume.volumeKg, 1220);
      expect(volume.date, DateTime(2026, 11, 8));
    });

    test('1RM estimé : Epley, distinct de la charge réellement soulevée', () {
      // 60×10 → 60 × (1 + 10/30) = 80
      // 60×8  → 60 × (1 + 8/30)  = 76
      // 62,5×8  → 62,5 × (1 + 8/30)  ≈ 79,17
      // 60×12 → 60 × (1 + 12/30) = 84   ← maximum
      // 62,5×10 → 62,5 × (1 + 10/30) ≈ 83,33
      final estimate = StatsLogic.recordsFor(sessions, 'bench')!.estimated1Rm!;
      expect(estimate.valueKg, closeTo(84, 0.001));
      expect(estimate.fromWeightKg, 60);
      expect(estimate.fromReps, 12);
      // L'estimation dépasse la charge maximale réellement enregistrée (62,5).
      expect(estimate.valueKg, greaterThan(62.5));
    });

    test('epley : valeurs de référence', () {
      expect(StatsLogic.epley(100, 1), closeTo(103.333, 0.001));
      expect(StatsLogic.epley(100, 5), closeTo(116.667, 0.001));
      expect(StatsLogic.epley(100, 10), closeTo(133.333, 0.001));
    });

    test('pas d\'estimation au-delà de 12 répétitions ni sans charge', () {
      final records = StatsLogic.recordsFor([
        session(
          'x',
          DateTime(2026, 11, 1),
          results: [
            bench([(40, 20), (0, 15)]),
          ],
        ),
      ], 'bench')!;
      expect(records.estimated1Rm, isNull);
      expect(records.maxWeight!.weightKg, 40);
    });

    test('exercice absent : pas de records', () {
      expect(StatsLogic.recordsFor(sessions, 'squat'), isNull);
      expect(StatsLogic.maxWeightSeries(sessions, 'squat'), isEmpty);
      expect(StatsLogic.recordsFor(const [], 'bench'), isNull);
    });

    test('les séances sans résultats sont ignorées', () {
      final mixed = [session('old', DateTime(2026, 10, 1)), ...sessions];
      expect(StatsLogic.exerciseOptions(mixed).first.sessionCount, 3);
    });

    test('allRecords : une ligne par exercice', () {
      final all = StatsLogic.allRecords(sessions);
      expect(all, hasLength(1));
      expect(all.first.maxWeight!.weightKg, 62.5);
    });
  });
}
