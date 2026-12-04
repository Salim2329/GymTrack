import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart' as flutter_material;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/goals/domain/entities/goal.dart';
import 'package:gymtrack/features/goals/presentation/pages/goal_form_page.dart';
import 'package:gymtrack/features/goals/presentation/pages/goals_page.dart';
import 'package:gymtrack/features/goals/presentation/providers/goal_providers.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';
import 'package:gymtrack/features/progress/domain/entities/body_measurement.dart';
import 'package:gymtrack/features/progress/presentation/providers/progress_providers.dart';

Goal goal(
  String id,
  String title,
  GoalType type,
  GoalStatus status, {
  double target = 3,
}) => Goal(
  id: id,
  title: title,
  type: type,
  targetValue: target,
  unit: type.unit,
  startDate: DateTime(2026, 11, 1),
  status: status,
);

flutter_material.Widget app(
  flutter_material.Widget home,
  List<dynamic> overrides,
) => ProviderScope(
  overrides: [
    userProfileProvider.overrideWith((ref) => Stream.value(null)),
    measurementsProvider.overrideWith(
      (ref) => Stream.value(const <BodyMeasurement>[]),
    ),
    ...overrides,
  ],
  child: flutter_material.MaterialApp(
    theme: AppTheme.dark,
    home: home,
  ),
);

void main() {
  testWidgets('liste : objectifs regroupés par statut, avec progression', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const GoalsPage(), [
        goalEvaluationsProvider.overrideWithValue(
          AsyncData([
            GoalEvaluation(
              goal(
                'a',
                '3 séances par semaine',
                GoalType.sessionsPerWeek,
                GoalStatus.inProgress,
              ),
              const GoalProgress(
                current: 2,
                target: 3,
                fraction: 2 / 3,
                reached: false,
                overdue: false,
              ),
            ),
            GoalEvaluation(
              goal(
                'b',
                '10 séances',
                GoalType.totalSessions,
                GoalStatus.completed,
                target: 10,
              ),
              const GoalProgress(
                current: 10,
                target: 10,
                fraction: 1,
                reached: true,
                overdue: false,
              ),
            ),
          ]),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('En cours'), findsOneWidget);
    expect(find.text('Atteints'), findsOneWidget);
    expect(find.text('Annulés'), findsNothing);
    expect(find.text('2 séances / 3 séances'), findsOneWidget);
    expect(find.text('66 %'), findsOneWidget);
    expect(find.text('Objectif atteint'), findsOneWidget);
  });

  testWidgets('liste vide : état vide', (tester) async {
    await tester.pumpWidget(
      app(const GoalsPage(), [
        goalEvaluationsProvider.overrideWithValue(
          const AsyncData(<GoalEvaluation>[]),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucun objectif'), findsOneWidget);
  });

  testWidgets('formulaire : titre et cible obligatoires', (tester) async {
    await tester.pumpWidget(
      app(const GoalFormPage(), [
        goalsProvider.overrideWith((ref) => Stream.value(const <Goal>[])),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Le titre est obligatoire.'), findsOneWidget);
    expect(find.text('La cible est obligatoire.'), findsOneWidget);
  });

  testWidgets('formulaire : cible hors bornes refusée', (tester) async {
    await tester.pumpWidget(
      app(const GoalFormPage(), [
        goalsProvider.overrideWith((ref) => Stream.value(const <Goal>[])),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(flutter_material.TextFormField, 'Titre'),
      'Test',
    );
    // Type par défaut « Séances par semaine » : bornes 1 à 14.
    await tester.enterText(
      find.widgetWithText(
        flutter_material.TextFormField,
        'Valeur cible (séances)',
      ),
      '20',
    );
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('entre 1 et 14'), findsOneWidget);
  });
}
