import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/workout_plans/domain/entities/workout_plan.dart';
import 'package:gymtrack/features/workout_plans/presentation/pages/workouts_home_page.dart';
import 'package:gymtrack/features/workout_plans/presentation/providers/workout_plan_providers.dart';

Widget app(List<WorkoutPlan> plans) => ProviderScope(
  overrides: [plansProvider.overrideWith((ref) => Stream.value(plans))],
  child: MaterialApp(theme: AppTheme.dark, home: const WorkoutsHomePage()),
);

void main() {
  testWidgets('sans programme : état vide', (tester) async {
    await tester.pumpWidget(app(const []));
    await tester.pumpAndSettle();

    expect(find.text('Aucun programme'), findsOneWidget);
    expect(find.text('Créer un programme'), findsOneWidget);
  });

  testWidgets('avec des programmes : actifs puis archivés', (tester) async {
    await tester.pumpWidget(
      app(const [
        WorkoutPlan(
          id: 'p1',
          name: 'Push Day',
          goalType: GoalType.hypertrophy,
          exerciseCount: 5,
        ),
        WorkoutPlan(
          id: 'p2',
          name: 'Ancien programme',
          goalType: GoalType.strength,
          isActive: false,
          exerciseCount: 1,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Push Day'), findsOneWidget);
    expect(find.text('Hypertrophie · 5 exercices'), findsOneWidget);
    expect(find.text('Archivés'), findsOneWidget);
    expect(find.text('Force · 1 exercice'), findsOneWidget);
  });
}
