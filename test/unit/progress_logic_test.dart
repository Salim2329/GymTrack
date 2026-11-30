import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/formatters.dart';
import 'package:gymtrack/features/progress/domain/entities/body_measurement.dart';
import 'package:gymtrack/features/progress/domain/progress_logic.dart';

BodyMeasurement m(String id, DateTime date, Map<BodyMetric, double> values) =>
    BodyMeasurement(id: id, recordedAt: date, values: values);

void main() {
  final measurements = [
    // De la plus récente à la plus ancienne, comme le flux Firestore.
    m('c', DateTime(2026, 11, 20), {BodyMetric.waist: 80}),
    m('b', DateTime(2026, 11, 10), {
      BodyMetric.weight: 74.5,
      BodyMetric.waist: 82,
    }),
    m('a', DateTime(2026, 10, 1), {BodyMetric.weight: 76}),
  ];

  group('series', () {
    test('trie par date croissante et ignore les valeurs absentes', () {
      final points = ProgressLogic.series(measurements, BodyMetric.weight);
      expect(points.map((p) => p.value), [76, 74.5]);
      expect(points.first.date.isBefore(points.last.date), isTrue);
    });

    test('filtre depuis une date', () {
      final points = ProgressLogic.series(
        measurements,
        BodyMetric.weight,
        since: DateTime(2026, 11, 1),
      );
      expect(points.map((p) => p.value), [74.5]);
    });

    test('mesure jamais renseignée : liste vide', () {
      expect(ProgressLogic.series(measurements, BodyMetric.chest), isEmpty);
    });
  });

  group('change', () {
    test('moins de deux points : pas d\'évolution', () {
      expect(ProgressLogic.change(const []), isNull);
      expect(ProgressLogic.change([MetricPoint(DateTime(2026), 70)]), isNull);
    });

    test('variation entre le premier et le dernier point', () {
      final change = ProgressLogic.change(
        ProgressLogic.series(measurements, BodyMetric.weight),
      )!;
      expect(change.delta, -1.5);
    });
  });

  test(
    'latestValue : dernière valeur connue, même absente de la dernière mesure',
    () {
      // La mesure la plus récente ne contient pas le poids.
      expect(ProgressLogic.latestValue(measurements, BodyMetric.weight), 74.5);
      expect(ProgressLogic.latestValue(measurements, BodyMetric.waist), 80);
      expect(ProgressLogic.latestValue(measurements, BodyMetric.hips), isNull);
    },
  );

  group('compare', () {
    test('lignes pour les mesures présentes dans l\'une ou l\'autre', () {
      final rows = ProgressLogic.compare(measurements[2], measurements[1]);
      expect(rows.map((r) => r.metric), [BodyMetric.weight, BodyMetric.waist]);

      final weight = rows.firstWhere((r) => r.metric == BodyMetric.weight);
      expect(weight.delta, -1.5);

      // La taille n'existe qu'en B : pas d'écart calculable.
      final waist = rows.firstWhere((r) => r.metric == BodyMetric.waist);
      expect(waist.a, isNull);
      expect(waist.b, 82);
      expect(waist.delta, isNull);
    });
  });

  group('ProgressPeriod', () {
    final now = DateTime(2026, 11, 18, 15);

    test('bornes des périodes', () {
      expect(ProgressPeriod.days30.startDate(now), DateTime(2026, 10, 20));
      expect(ProgressPeriod.days90.startDate(now), DateTime(2026, 8, 18));
      expect(ProgressPeriod.year.startDate(now), DateTime(2025, 11, 18));
      expect(ProgressPeriod.all.startDate(now), isNull);
    });
  });

  test('une mesure vide n\'a aucune valeur', () {
    expect(m('x', DateTime(2026), {}).hasAnyValue, isFalse);
    expect(m('y', DateTime(2026), {BodyMetric.arm: 34}).hasAnyValue, isTrue);
  });

  test('formats de nombres', () {
    expect(Formatters.decimal(75), '75');
    expect(Formatters.decimal(75.5), '75,5');
    expect(Formatters.decimal(100), '100');
    expect(Formatters.decimal(80, digits: 0), '80');
    expect(Formatters.signed(1.2), '+1,2');
    expect(Formatters.signed(-0.8), '−0,8');
    expect(Formatters.signed(0.04), '0');
  });
}
