import '../../../history/domain/entities/workout_session_summary.dart';

enum GoalType {
  sessionsPerWeek(
    'sessions_per_week',
    'Séances par semaine',
    'séances',
    1,
    14,
    true,
  ),
  totalSessions(
    'total_sessions',
    'Nombre total de séances',
    'séances',
    1,
    100000,
    true,
  ),
  bodyWeight('body_weight', 'Poids corporel cible', 'kg', 20, 500, false),
  exerciseWeight(
    'exercise_weight',
    'Charge sur un exercice',
    'kg',
    1,
    1000,
    false,
  ),
  exerciseReps(
    'exercise_reps',
    'Répétitions sur un exercice',
    'répétitions',
    1,
    1000,
    true,
  ),
  volume('volume', 'Volume d\'entraînement', 'kg', 1, 10000000, false);

  const GoalType(
    this.value,
    this.label,
    this.unit,
    this.min,
    this.max,
    this.integer,
  );

  final String value;
  final String label;

  /// Unité de la valeur cible.
  final String unit;

  /// Bornes acceptées pour la valeur cible.
  final double min;
  final double max;
  final bool integer;

  bool get needsExercise =>
      this == GoalType.exerciseWeight || this == GoalType.exerciseReps;

  /// Se renouvelle chaque semaine : jamais terminé automatiquement.
  bool get isRecurring => this == GoalType.sessionsPerWeek;

  static GoalType? fromValue(String? value) =>
      GoalType.values.where((t) => t.value == value).firstOrNull;
}

enum GoalStatus {
  inProgress('in_progress'),
  completed('completed'),
  cancelled('cancelled');

  const GoalStatus(this.value);
  final String value;

  static GoalStatus fromValue(String? value) =>
      GoalStatus.values.where((s) => s.value == value).firstOrNull ??
      GoalStatus.inProgress;
}

class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.type,
    required this.targetValue,
    required this.unit,
    required this.startDate,
    required this.status,
    this.description,
    this.exerciseId,
    this.exerciseName,
    this.deadline,
    this.startValue,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String? description;
  final GoalType type;

  /// Pour les objectifs liés à un exercice.
  final String? exerciseId;
  final String? exerciseName;

  final double targetValue;
  final String unit;
  final DateTime startDate;
  final DateTime? deadline;

  /// Poids de départ (objectif de poids corporel uniquement).
  final double? startValue;
  final GoalStatus status;
  final DateTime? createdAt;
  final DateTime? completedAt;
}

/// Données saisies pour créer ou modifier un objectif.
class GoalDraft {
  const GoalDraft({
    required this.title,
    required this.type,
    required this.targetValue,
    this.description,
    this.exerciseId,
    this.exerciseName,
    this.deadline,
    this.startValue,
  });

  final String title;
  final String? description;
  final GoalType type;
  final String? exerciseId;
  final String? exerciseName;
  final double targetValue;
  final DateTime? deadline;
  final double? startValue;
}

class GoalProgress {
  const GoalProgress({
    required this.current,
    required this.target,
    required this.fraction,
    required this.reached,
    required this.overdue,
  });

  /// Valeur actuelle calculée (null : donnée manquante, ex. aucun poids mesuré).
  final double? current;
  final double target;

  /// Avancement borné entre 0 et 1 (null : non calculable).
  final double? fraction;
  final bool reached;
  final bool overdue;

  /// Pourcentage arrondi vers le bas : 100 % seulement si réellement atteint.
  int? get percent => fraction == null ? null : (fraction! * 100).floor();
}

class GoalEvaluation {
  const GoalEvaluation(this.goal, this.progress);

  final Goal goal;
  final GoalProgress progress;
}

/// Séances nécessaires aux calculs (réexporté pour les tests).
typedef GoalSessions = List<WorkoutSessionSummary>;
