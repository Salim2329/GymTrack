import 'workout_session_summary.dart';

class SetDetail {
  const SetDetail({
    required this.number,
    required this.weightKg,
    required this.reps,
    required this.isCompleted,
  });

  final int number;
  final double weightKg;
  final int reps;
  final bool isCompleted;

  double get volumeKg => isCompleted ? weightKg * reps : 0;
}

class ExerciseDetail {
  const ExerciseDetail({
    required this.name,
    required this.order,
    required this.sets,
  });

  final String name;
  final int order;
  final List<SetDetail> sets;

  int get completedSets => sets.where((s) => s.isCompleted).length;
  double get volumeKg => sets.fold(0.0, (sum, s) => sum + s.volumeKg);
}

class SessionDetail {
  const SessionDetail({required this.summary, required this.exercises});

  final WorkoutSessionSummary summary;
  final List<ExerciseDetail> exercises;

  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets.length);
  int get completedSets => exercises.fold(0, (sum, e) => sum + e.completedSets);
}
