class ExerciseCategory {
  const ExerciseCategory({
    required this.id,
    required this.name,
    required this.displayName,
    required this.icon,
    required this.order,
  });

  final String id;
  final String name;
  final String displayName;
  final String icon;
  final int order;
}
