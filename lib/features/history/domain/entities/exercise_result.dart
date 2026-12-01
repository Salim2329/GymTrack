class SetResult {
  const SetResult({required this.weightKg, required this.reps});

  final double weightKg;
  final int reps;

  double get volumeKg => weightKg * reps;
}

/// Séries validées d'un exercice pendant une séance.
class ExerciseResult {
  const ExerciseResult({
    required this.exerciseId,
    required this.name,
    required this.categoryId,
    required this.sets,
  });

  final String exerciseId;
  final String name;
  final String categoryId;
  final List<SetResult> sets;

  double get volumeKg => sets.fold(0.0, (sum, s) => sum + s.volumeKg);
}
