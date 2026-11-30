import 'entities/body_measurement.dart';

class MetricPoint {
  const MetricPoint(this.date, this.value);

  final DateTime date;
  final double value;
}

class MetricChange {
  const MetricChange({required this.first, required this.last});

  final MetricPoint first;
  final MetricPoint last;

  double get delta => last.value - first.value;
}

class CompareRow {
  const CompareRow({required this.metric, this.a, this.b});

  final BodyMetric metric;
  final double? a;
  final double? b;

  /// Écart B − A, uniquement si les deux valeurs existent.
  double? get delta => (a != null && b != null) ? b! - a! : null;
}

enum ProgressPeriod {
  days30('30 jours'),
  days90('3 mois'),
  year('1 an'),
  all('Tout');

  const ProgressPeriod(this.label);
  final String label;

  DateTime? startDate(DateTime now) {
    switch (this) {
      case ProgressPeriod.days30:
        return DateTime(now.year, now.month, now.day - 29);
      case ProgressPeriod.days90:
        return DateTime(now.year, now.month - 3, now.day);
      case ProgressPeriod.year:
        return DateTime(now.year - 1, now.month, now.day);
      case ProgressPeriod.all:
        return null;
    }
  }
}

abstract final class ProgressLogic {
  /// Points d'une mesure, du plus ancien au plus récent, depuis [since].
  static List<MetricPoint> series(
    List<BodyMeasurement> measurements,
    BodyMetric metric, {
    DateTime? since,
  }) {
    final points = <MetricPoint>[
      for (final m in measurements)
        if (m.value(metric) != null &&
            (since == null || !m.recordedAt.isBefore(since)))
          MetricPoint(m.recordedAt, m.value(metric)!),
    ];
    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// Évolution entre le premier et le dernier point (null : moins de 2 points).
  static MetricChange? change(List<MetricPoint> points) => points.length < 2
      ? null
      : MetricChange(first: points.first, last: points.last);

  /// Dernière valeur connue d'une mesure, même si la mesure la plus récente
  /// ne la contient pas.
  static double? latestValue(
    List<BodyMeasurement> measurements,
    BodyMetric metric,
  ) {
    final points = series(measurements, metric);
    return points.isEmpty ? null : points.last.value;
  }

  /// Compare deux mesures, pour chaque mensuration renseignée dans l'une ou l'autre.
  static List<CompareRow> compare(BodyMeasurement a, BodyMeasurement b) => [
    for (final metric in BodyMetric.values)
      if (a.value(metric) != null || b.value(metric) != null)
        CompareRow(metric: metric, a: a.value(metric), b: b.value(metric)),
  ];
}
