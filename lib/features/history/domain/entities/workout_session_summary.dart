class WorkoutSessionSummary {
  const WorkoutSessionSummary({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.durationSeconds,
    required this.totalVolumeKg,
    this.planId,
    this.exerciseCount,
    this.completedSets,
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final int durationSeconds;
  final double totalVolumeKg;

  /// Absent pour une séance libre.
  final String? planId;

  /// Absents des séances enregistrées avant l'étape 11.
  final int? exerciseCount;
  final int? completedSets;

  Duration get duration => Duration(seconds: durationSeconds);
}
