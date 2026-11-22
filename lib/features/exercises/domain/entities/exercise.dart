enum Difficulty {
  beginner('beginner', 'Débutant'),
  intermediate('intermediate', 'Intermédiaire'),
  advanced('advanced', 'Avancé');

  const Difficulty(this.value, this.label);
  final String value;
  final String label;

  static Difficulty fromValue(String? value) =>
      Difficulty.values.where((e) => e.value == value).firstOrNull ??
      Difficulty.beginner;
}

enum Equipment {
  barbell('barbell', 'Barre'),
  dumbbell('dumbbell', 'Haltères'),
  machine('machine', 'Machine'),
  cable('cable', 'Poulie'),
  bodyweight('bodyweight', 'Poids du corps'),
  other('other', 'Autre');

  const Equipment(this.value, this.label);
  final String value;
  final String label;

  static Equipment fromValue(String? value) =>
      Equipment.values.where((e) => e.value == value).firstOrNull ??
      Equipment.other;
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.equipment,
    required this.difficulty,
    this.secondaryMuscles = const [],
    this.description,
    this.instructions = const [],
    this.imageUrl,
    this.isCustom = false,
    this.ownerId,
    this.createdAt,
  });

  final String id;
  final String name;
  final String categoryId;
  final Equipment equipment;
  final Difficulty difficulty;
  final List<String> secondaryMuscles;
  final String? description;
  final List<String> instructions;
  final String? imageUrl;
  final bool isCustom;
  final String? ownerId;
  final DateTime? createdAt;
}

/// Données saisies pour créer ou modifier un exercice personnalisé.
class ExerciseDraft {
  const ExerciseDraft({
    required this.name,
    required this.categoryId,
    required this.equipment,
    required this.difficulty,
    this.secondaryMuscles = const [],
    this.description,
    this.instructions = const [],
  });

  final String name;
  final String categoryId;
  final Equipment equipment;
  final Difficulty difficulty;
  final List<String> secondaryMuscles;
  final String? description;
  final List<String> instructions;
}
