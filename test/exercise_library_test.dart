import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise_category.dart';
import 'package:gymtrack/features/exercises/presentation/pages/exercise_library_page.dart';
import 'package:gymtrack/features/exercises/presentation/providers/exercise_providers.dart';

void main() {
  testWidgets('affiche les exercices et filtre sans tenir compte des accents', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith(
            (ref) => Stream.value(const [
              ExerciseCategory(
                id: 'chest',
                name: 'Chest',
                displayName: 'Pectoraux',
                icon: 'chest',
                order: 1,
              ),
            ]),
          ),
          predefinedExercisesProvider.overrideWith(
            (ref) => Stream.value(const [
              Exercise(
                id: 'bench',
                name: 'Développé couché',
                categoryId: 'chest',
                equipment: Equipment.barbell,
                difficulty: Difficulty.intermediate,
              ),
              Exercise(
                id: 'squat',
                name: 'Squat',
                categoryId: 'legs',
                equipment: Equipment.barbell,
                difficulty: Difficulty.intermediate,
              ),
            ]),
          ),
          customExercisesProvider.overrideWith(
            (ref) => Stream.value(const <Exercise>[]),
          ),
          favoriteIdsProvider.overrideWith(
            (ref) => Stream.value(const <String>{}),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const ExerciseLibraryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Développé couché'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'developpe');
    await tester.pumpAndSettle();

    expect(find.text('Développé couché'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });
}
