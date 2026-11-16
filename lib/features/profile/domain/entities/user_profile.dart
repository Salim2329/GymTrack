enum FitnessLevel {
  beginner('beginner', 'Débutant'),
  intermediate('intermediate', 'Intermédiaire'),
  advanced('advanced', 'Avancé');

  const FitnessLevel(this.value, this.label);
  final String value;
  final String label;

  static FitnessLevel? fromValue(String? value) =>
      FitnessLevel.values.where((e) => e.value == value).firstOrNull;
}

enum PrimaryGoal {
  muscleGain('muscle_gain', 'Prise de masse'),
  weightLoss('weight_loss', 'Perte de poids'),
  strength('strength', 'Force'),
  maintenance('maintenance', 'Maintien'),
  generalFitness('general_fitness', 'Forme générale');

  const PrimaryGoal(this.value, this.label);
  final String value;
  final String label;

  static PrimaryGoal? fromValue(String? value) =>
      PrimaryGoal.values.where((e) => e.value == value).firstOrNull;
}

enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.value);
  final String value;

  static WeightUnit fromValue(String? value) =>
      WeightUnit.values.where((e) => e.value == value).firstOrNull ??
      WeightUnit.kg;
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    this.email,
    this.photoUrl,
    this.birthDate,
    this.heightCm,
    this.currentWeightKg,
    this.fitnessLevel,
    this.primaryGoal,
    this.weightUnit = WeightUnit.kg,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final DateTime? birthDate;
  final int? heightCm;
  final double? currentWeightKg;
  final FitnessLevel? fitnessLevel;
  final PrimaryGoal? primaryGoal;
  final WeightUnit weightUnit;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
