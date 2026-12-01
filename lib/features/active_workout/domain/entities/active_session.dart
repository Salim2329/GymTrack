const _unset = Object();

enum SessionStatus {
  inProgress('in_progress'),
  paused('paused'),
  completed('completed'),
  cancelled('cancelled');

  const SessionStatus(this.value);
  final String value;

  static SessionStatus fromValue(String? value) =>
      SessionStatus.values.where((s) => s.value == value).firstOrNull ??
      SessionStatus.inProgress;

  /// Une séance active peut encore être modifiée.
  bool get isActive =>
      this == SessionStatus.inProgress || this == SessionStatus.paused;

  bool canTransitionTo(SessionStatus next) {
    switch (this) {
      case SessionStatus.inProgress:
        return next == SessionStatus.paused ||
            next == SessionStatus.completed ||
            next == SessionStatus.cancelled;
      case SessionStatus.paused:
        return next == SessionStatus.inProgress ||
            next == SessionStatus.completed ||
            next == SessionStatus.cancelled;
      case SessionStatus.completed:
      case SessionStatus.cancelled:
        return false;
    }
  }
}

class SetEntry {
  const SetEntry({
    required this.id,
    this.weightKg = 0,
    this.reps = 0,
    this.isCompleted = false,
    this.completedAt,
  });

  final String id;
  final double weightKg;
  final int reps;
  final bool isCompleted;
  final DateTime? completedAt;

  SetEntry copyWith({
    double? weightKg,
    int? reps,
    bool? isCompleted,
    Object? completedAt = _unset,
  }) {
    return SetEntry(
      id: id,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: identical(completedAt, _unset)
          ? this.completedAt
          : completedAt as DateTime?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'weightKg': weightKg,
    'reps': reps,
    'isCompleted': isCompleted,
    'completedAt': completedAt?.toIso8601String(),
  };

  factory SetEntry.fromJson(Map<String, dynamic> json) => SetEntry(
    id: json['id'] as String,
    weightKg: (json['weightKg'] as num).toDouble(),
    reps: (json['reps'] as num).toInt(),
    isCompleted: json['isCompleted'] as bool,
    completedAt: json['completedAt'] == null
        ? null
        : DateTime.parse(json['completedAt'] as String),
  );
}

class SessionExercise {
  const SessionExercise({
    required this.id,
    required this.exerciseId,
    required this.name,
    required this.sets,
    this.categoryId = '',
    this.restSeconds = 90,
  });

  final String id;
  final String exerciseId;

  /// Nom au moment de la séance (snapshot, voir 8.5).
  final String name;

  /// Catégorie musculaire de l'exercice (vide : inconnue).
  final String categoryId;
  final int restSeconds;
  final List<SetEntry> sets;

  SessionExercise copyWith({List<SetEntry>? sets}) => SessionExercise(
    id: id,
    exerciseId: exerciseId,
    name: name,
    categoryId: categoryId,
    restSeconds: restSeconds,
    sets: sets ?? this.sets,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'exerciseId': exerciseId,
    'name': name,
    'categoryId': categoryId,
    'restSeconds': restSeconds,
    'sets': sets.map((s) => s.toJson()).toList(),
  };

  factory SessionExercise.fromJson(Map<String, dynamic> json) =>
      SessionExercise(
        id: json['id'] as String,
        exerciseId: json['exerciseId'] as String,
        name: json['name'] as String,
        categoryId: (json['categoryId'] as String?) ?? '',
        restSeconds: (json['restSeconds'] as num).toInt(),
        sets: (json['sets'] as List)
            .map((s) => SetEntry.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

class ActiveSession {
  const ActiveSession({
    required this.id,
    required this.name,
    required this.status,
    required this.startedAt,
    required this.exercises,
    this.planId,
    this.pausedAt,
    this.accumulatedPause = Duration.zero,
    this.restEndsAt,
    this.currentExerciseIndex = 0,
  });

  final String id;
  final String? planId;
  final String name;
  final SessionStatus status;
  final DateTime startedAt;

  /// Non null uniquement pendant une pause.
  final DateTime? pausedAt;
  final Duration accumulatedPause;

  /// Heure de fin du repos en cours (null : pas de repos actif).
  final DateTime? restEndsAt;
  final int currentExerciseIndex;
  final List<SessionExercise> exercises;

  ActiveSession copyWith({
    SessionStatus? status,
    Object? pausedAt = _unset,
    Duration? accumulatedPause,
    Object? restEndsAt = _unset,
    int? currentExerciseIndex,
    List<SessionExercise>? exercises,
  }) {
    return ActiveSession(
      id: id,
      planId: planId,
      name: name,
      status: status ?? this.status,
      startedAt: startedAt,
      pausedAt: identical(pausedAt, _unset)
          ? this.pausedAt
          : pausedAt as DateTime?,
      accumulatedPause: accumulatedPause ?? this.accumulatedPause,
      restEndsAt: identical(restEndsAt, _unset)
          ? this.restEndsAt
          : restEndsAt as DateTime?,
      currentExerciseIndex: currentExerciseIndex ?? this.currentExerciseIndex,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'planId': planId,
    'name': name,
    'status': status.value,
    'startedAt': startedAt.toIso8601String(),
    'pausedAt': pausedAt?.toIso8601String(),
    'accumulatedPauseMs': accumulatedPause.inMilliseconds,
    'restEndsAt': restEndsAt?.toIso8601String(),
    'currentExerciseIndex': currentExerciseIndex,
    'exercises': exercises.map((e) => e.toJson()).toList(),
  };

  factory ActiveSession.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);

    return ActiveSession(
      id: json['id'] as String,
      planId: json['planId'] as String?,
      name: json['name'] as String,
      status: SessionStatus.fromValue(json['status'] as String?),
      startedAt: DateTime.parse(json['startedAt'] as String),
      pausedAt: date('pausedAt'),
      accumulatedPause: Duration(
        milliseconds: (json['accumulatedPauseMs'] as num).toInt(),
      ),
      restEndsAt: date('restEndsAt'),
      currentExerciseIndex: (json['currentExerciseIndex'] as num).toInt(),
      exercises: (json['exercises'] as List)
          .map((e) => SessionExercise.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
