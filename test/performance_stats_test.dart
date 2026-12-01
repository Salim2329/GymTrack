import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/exercises/domain/entities/exercise_category.dart';
import 'package:gymtrack/features/exercises/presentation/providers/exercise_providers.dart';
import 'package:gymtrack/features/history/domain/entities/exercise_result.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';
import 'package:gymtrack/features/statistics/presentation/widgets/performance_stats_view.dart';

Widget app(List<WorkoutSessionSummary> sessions) => ProviderScope(
  overrides: [
    completedSessionsProvider.overrideWith((ref) => Stream.value(sessions)),
    userProfileProvider.overrideWith((ref) => Stream.value(null)),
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
  ],
  child: MaterialApp(
    theme: AppTheme.dark,
    home: const Scaffold(body: PerformanceStatsView()),
  ),
);

void main() {
  testWidgets('sans séance : état vide', (tester) async {
    await tester.pumpWidget(app(const []));
    await tester.pumpAndSettle();

    expect(find.text('Aucune séance terminée'), findsOneWidget);
  });

  testWidgets('avec séances : indicateurs, graphiques et records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await tester.pumpWidget(
      app([
        WorkoutSessionSummary(
          id: 'a',
          name: 'Push',
          startedAt: now.subtract(const Duration(days: 1)),
          durationSeconds: 3600,
          totalVolumeKg: 1100,
          results: const [
            ExerciseResult(
              exerciseId: 'bench',
              name: 'Développé couché',
              categoryId: 'chest',
              sets: [
                SetResult(weightKg: 60, reps: 10),
                SetResult(weightKg: 62.5, reps: 8),
              ],
            ),
          ],
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Séances au total'), findsOneWidget);
    expect(find.text('Séances par semaine'), findsOneWidget);
    expect(find.byType(BarChart), findsNWidgets(2));
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.text('Pectoraux'), findsOneWidget);
    expect(find.text('Records : Développé couché'), findsOneWidget);
    expect(find.textContaining('1RM estimé'), findsOneWidget);
    expect(
      find.textContaining('Ce n\'est pas une charge réellement soulevée'),
      findsOneWidget,
    );
  });

  testWidgets(
    'séances anciennes sans résumé : totaux affichés, message explicatif',
    (tester) async {
      tester.view.physicalSize = const Size(900, 5000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        app([
          WorkoutSessionSummary(
            id: 'old',
            name: 'Ancienne',
            startedAt: DateTime.now().subtract(const Duration(days: 3)),
            durationSeconds: 1800,
            totalVolumeKg: 500,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Séances au total'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(
        find.textContaining('depuis la mise à jour des statistiques'),
        findsWidgets,
      );
    },
  );
}
