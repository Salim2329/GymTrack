enum GoalType {
  strength('strength', 'Force'),
  hypertrophy('hypertrophy', 'Hypertrophie'),
  endurance('endurance', 'Endurance'),
  general('general', 'Général');

  const GoalType(this.value, this.label);
  final String value;
  final String label;

  static GoalType fromValue(String? value) =>
      GoalType.values.where((e) => e.value == value).firstOrNull ??
      GoalType.general;
}

class WorkoutPlan {
  const WorkoutPlan({
    required this.id,
    required this.name,
    required this.goalType,
    this.description,
    this.isActive = true,
    this.exerciseCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String? description;
  final GoalType goalType;
  final bool isActive;
  final int exerciseCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

const _unset = Object();

/// Un exercice dans un programme. [id] est null tant qu'il n'est pas enregistré.
class PlanExercise {
  const PlanExercise({
    this.id,
    required this.exerciseId,
    this.order = 0,
    this.targetSets = 3,
    this.targetReps = 10,
    this.restSeconds = 90,
    this.notes,
  });

  final String? id;
  final String exerciseId;
  final int order;
  final int targetSets;
  final int targetReps;
  final int restSeconds;
  final String? notes;

  PlanExercise copyWith({
    int? order,
    int? targetSets,
    int? targetReps,
    int? restSeconds,
    Object? notes = _unset,
  }) {
    return PlanExercise(
      id: id,
      exerciseId: exerciseId,
      order: order ?? this.order,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      restSeconds: restSeconds ?? this.restSeconds,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
    );
  }
}

/// Informations générales saisies pour créer ou modifier un programme.
class PlanDraft {
  const PlanDraft({
    required this.name,
    required this.goalType,
    this.description,
  });

  final String name;
  final GoalType goalType;
  final String? description;
}
