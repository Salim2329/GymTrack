class ExerciseSummary {
  const ExerciseSummary({
    required this.name,
    required this.completedSets,
    required this.totalSets,
    required this.volumeKg,
  });

  final String name;
  final int completedSets;
  final int totalSets;
  final double volumeKg;
}

/// Résultat d'une séance terminée.
class SessionSummary {
  const SessionSummary({
    required this.sessionId,
    required this.name,
    required this.startedAt,
    required this.finishedAt,
    required this.duration,
    required this.totalVolumeKg,
    required this.completedSets,
    required this.totalSets,
    required this.exercises,
  });

  final String sessionId;
  final String name;
  final DateTime startedAt;
  final DateTime finishedAt;
  final Duration duration;
  final double totalVolumeKg;
  final int completedSets;
  final int totalSets;
  final List<ExerciseSummary> exercises;
}
