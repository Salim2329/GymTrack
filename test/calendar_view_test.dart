import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/core/utils/formatters.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';
import 'package:gymtrack/features/planning/domain/entities/planned_session.dart';
import 'package:gymtrack/features/planning/presentation/providers/planning_providers.dart';
import 'package:gymtrack/features/planning/presentation/widgets/calendar_view.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';

Widget app(
  List<WorkoutSessionSummary> sessions,
  List<PlannedSession> planned,
) => ProviderScope(
  overrides: [
    completedSessionsProvider.overrideWith((ref) => Stream.value(sessions)),
    plannedSessionsProvider.overrideWith((ref) => Stream.value(planned)),
    userProfileProvider.overrideWith((ref) => Stream.value(null)),
  ],
  child: MaterialApp(
    theme: AppTheme.dark,
    home: const Scaffold(body: CalendarView()),
  ),
);

void main() {
  setUp(() {});

  testWidgets('mois en français, légende et jour vide', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(const [], const []));
    await tester.pumpAndSettle();

    expect(find.text(Formatters.monthYear(DateTime.now())), findsOneWidget);
    expect(find.text('Séance réalisée'), findsOneWidget);
    expect(find.text('Séance planifiée'), findsOneWidget);
    expect(
      find.text('Aucune séance réalisée ni planifiée ce jour.'),
      findsOneWidget,
    );
    expect(find.text('Planifier une séance'), findsOneWidget);
  });

  testWidgets(
    'le jour sélectionné affiche séance réalisée et séance planifiée',
    (tester) async {
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final now = DateTime.now();
      await tester.pumpWidget(
        app(
          [
            WorkoutSessionSummary(
              id: 's1',
              name: 'Push Day',
              startedAt: DateTime(now.year, now.month, now.day, 8),
              durationSeconds: 3600,
              totalVolumeKg: 1000,
              planId: 'p1',
            ),
          ],
          [
            PlannedSession(
              id: 'pl1',
              planId: 'p1',
              planName: 'Push Day',
              scheduledAt: DateTime(now.year, now.month, now.day, 18),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Carte de la séance réalisée + ligne de la séance planifiée.
      expect(find.text('Push Day'), findsNWidgets(2));
      expect(find.textContaining('Réalisée'), findsOneWidget);
      expect(find.textContaining('rappel activé'), findsOneWidget);
    },
  );
}
