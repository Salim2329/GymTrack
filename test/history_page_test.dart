import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/history/domain/entities/session_detail.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/presentation/pages/history_page.dart';
import 'package:gymtrack/features/history/presentation/pages/session_detail_page.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';
import 'package:gymtrack/features/workout_plans/domain/entities/workout_plan.dart';
import 'package:gymtrack/features/workout_plans/presentation/providers/workout_plan_providers.dart';

class FakeHistoryList extends HistoryListNotifier {
  FakeHistoryList(this.initial);

  final HistoryListState initial;

  @override
  Future<HistoryListState> build() async => initial;
}

Widget app(Widget home, List<Override> overrides) => ProviderScope(
  overrides: [
    userProfileProvider.overrideWith((ref) => Stream.value(null)),
    plansProvider.overrideWith(
      (ref) => Stream.value(const [
        WorkoutPlan(id: 'p1', name: 'Push Day', goalType: GoalType.hypertrophy),
      ]),
    ),
    ...overrides,
  ],
  child: MaterialApp(theme: AppTheme.dark, home: home),
);

void main() {
  testWidgets('liste groupée par mois, avec volume et filtres', (tester) async {
    await tester.pumpWidget(
      app(const HistoryPage(), [
        historyListProvider.overrideWith(
          () => FakeHistoryList(
            HistoryListState(
              hasMore: false,
              items: [
                WorkoutSessionSummary(
                  id: 'a',
                  name: 'Push Day',
                  startedAt: DateTime(2026, 11, 20),
                  durationSeconds: 3480,
                  totalVolumeKg: 4200,
                  exerciseCount: 5,
                  completedSets: 14,
                ),
                WorkoutSessionSummary(
                  id: 'b',
                  name: 'Séance libre',
                  startedAt: DateTime(2026, 10, 30),
                  durationSeconds: 2400,
                  totalVolumeKg: 900,
                ),
              ],
            ),
          ),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('4 200 kg'), findsOneWidget);
    expect(find.text('5 exercices · 14 séries'), findsOneWidget);
    expect(find.text('7 jours'), findsOneWidget);
    expect(find.text('Push Day'), findsWidgets); // carte + puce de programme
  });

  testWidgets('aucune séance : état vide', (tester) async {
    await tester.pumpWidget(
      app(const HistoryPage(), [
        historyListProvider.overrideWith(
          () => FakeHistoryList(
            const HistoryListState(items: [], hasMore: false),
          ),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucune séance terminée'), findsOneWidget);
  });

  testWidgets('détail : exercices, séries validées et non validées', (
    tester,
  ) async {
    final detail = SessionDetail(
      summary: WorkoutSessionSummary(
        id: 's1',
        name: 'Push Day',
        startedAt: DateTime(2026, 11, 20),
        durationSeconds: 3480,
        totalVolumeKg: 1100,
      ),
      exercises: const [
        ExerciseDetail(
          name: 'Développé couché',
          order: 1,
          sets: [
            SetDetail(number: 1, weightKg: 60, reps: 10, isCompleted: true),
            SetDetail(number: 2, weightKg: 62.5, reps: 8, isCompleted: true),
            SetDetail(number: 3, weightKg: 100, reps: 5, isCompleted: false),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      app(const SessionDetailPage(sessionId: 's1'), [
        sessionDetailProvider('s1').overrideWith((ref) async => detail),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Développé couché'), findsOneWidget);
    expect(find.text('60 kg × 10'), findsOneWidget);
    expect(find.text('62,5 kg × 8'), findsOneWidget);
    expect(find.text('Non validée'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget); // séries validées
    expect(find.text('1 100 kg'), findsWidgets); // volume séance + exercice
  });
}
