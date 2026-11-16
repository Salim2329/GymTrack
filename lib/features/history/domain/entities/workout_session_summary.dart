class WorkoutSessionSummary {
  const WorkoutSessionSummary({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.durationSeconds,
    required this.totalVolumeKg,
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final int durationSeconds;
  final double totalVolumeKg;

  Duration get duration => Duration(seconds: durationSeconds);
}
