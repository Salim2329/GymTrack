enum BodyMetric {
  weight('weightKg', 'Poids', 'kg', 20, 500),
  chest('chestCm', 'Poitrine', 'cm', 30, 300),
  arm('armCm', 'Bras', 'cm', 10, 100),
  waist('waistCm', 'Taille', 'cm', 30, 300),
  hips('hipsCm', 'Hanches', 'cm', 30, 300),
  thigh('thighCm', 'Cuisse', 'cm', 20, 150);

  const BodyMetric(this.field, this.label, this.unit, this.min, this.max);

  /// Nom du champ Firestore.
  final String field;
  final String label;

  /// Unité de stockage (kg ou cm).
  final String unit;
  final double min;
  final double max;
}

class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.recordedAt,
    required this.values,
    this.createdAt,
  });

  final String id;
  final DateTime recordedAt;

  /// Seules les mesures renseignées sont présentes (absent = non mesuré).
  final Map<BodyMetric, double> values;
  final DateTime? createdAt;

  double? value(BodyMetric metric) => values[metric];
  bool get hasAnyValue => values.isNotEmpty;
}

/// Données saisies pour créer ou modifier une mesure.
class MeasurementDraft {
  const MeasurementDraft({required this.recordedAt, required this.values});

  final DateTime recordedAt;
  final Map<BodyMetric, double> values;
}
