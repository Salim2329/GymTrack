import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/auth/domain/entities/app_user.dart';
import 'package:gymtrack/features/auth/presentation/providers/auth_providers.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';
import 'package:gymtrack/features/notifications/domain/entities/reminder_settings.dart';
import 'package:gymtrack/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:gymtrack/features/notifications/presentation/providers/notification_providers.dart';
import 'package:gymtrack/features/notifications/presentation/widgets/reminder_sync_watcher.dart';
import 'package:gymtrack/features/planning/domain/entities/planned_session.dart';
import 'package:gymtrack/features/planning/presentation/providers/planning_providers.dart';

import 'helpers/notification_fakes.dart';

Widget app(Widget home, List<Override> overrides) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith(
      (ref) => Stream.value(const AppUser(uid: 'u1')),
    ),
    ...overrides,
  ],
  child: MaterialApp(theme: AppTheme.dark, home: home),
);

void main() {
  testWidgets('activer le rappel demande la permission puis s\'enregistre', (
    tester,
  ) async {
    final service = FakeNotificationService();
    final store = InMemoryReminderSettingsStore();

    await tester.pumpWidget(
      app(const NotificationSettingsPage(), [
        notificationServiceProvider.overrideWithValue(service),
        reminderSettingsStoreProvider.overrideWithValue(store),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rappel d\'entraînement'));
    await tester.pumpAndSettle();

    expect(service.requestCount, 1);
    final saved = jsonDecode(store.data['u1']!) as Map<String, dynamic>;
    expect(saved['workoutEnabled'], true);
    expect(find.text('18:00'), findsOneWidget); // heure par défaut
  });

  testWidgets('permission refusée : le rappel reste désactivé', (tester) async {
    final service = FakeNotificationService()..grantOnRequest = false;
    final store = InMemoryReminderSettingsStore();

    await tester.pumpWidget(
      app(const NotificationSettingsPage(), [
        notificationServiceProvider.overrideWithValue(service),
        reminderSettingsStoreProvider.overrideWithValue(store),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rappel d\'entraînement'));
    await tester.pumpAndSettle();

    expect(service.requestCount, 1);
    expect(store.data['u1'], isNull);
    expect(find.textContaining('Notifications refusées'), findsOneWidget);
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('le bouton de test envoie une notification', (tester) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final service = FakeNotificationService()..enabled = true;
    await tester.pumpWidget(
      app(const NotificationSettingsPage(), [
        notificationServiceProvider.overrideWithValue(service),
        reminderSettingsStoreProvider.overrideWithValue(
          InMemoryReminderSettingsStore(),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Envoyer une notification de test'));
    await tester.pumpAndSettle();

    expect(service.testCount, 1);
  });

  testWidgets('la synchronisation programme les rappels', (tester) async {
    final service = FakeNotificationService()..enabled = true;
    final store = InMemoryReminderSettingsStore()
      ..data['u1'] = jsonEncode(
        const ReminderSettings(
          workoutEnabled: true,
          workoutWeekdays: {1, 2, 3, 4, 5, 6, 7},
        ).toJson(),
      );

    await tester.pumpWidget(
      app(const Scaffold(body: ReminderSyncWatcher()), [
        notificationServiceProvider.overrideWithValue(service),
        reminderSettingsStoreProvider.overrideWithValue(store),
        plannedSessionsProvider.overrideWith(
          (ref) => Stream.value(const <PlannedSession>[]),
        ),
        completedSessionsProvider.overrideWith(
          (ref) => Stream.value(const <WorkoutSessionSummary>[]),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // délai de regroupement
    await tester.pump();
    await tester.pump();

    expect(service.replaced, isNotEmpty);
    // Tous les jours à 18 h sur 14 jours : au moins les jours suivants.
    expect(service.replaced.last, isNotEmpty);
  });

  testWidgets('sans permission, rien n\'est programmé', (tester) async {
    final service = FakeNotificationService(); // permission non accordée
    final store = InMemoryReminderSettingsStore()
      ..data['u1'] = jsonEncode(
        const ReminderSettings(
          workoutEnabled: true,
          workoutWeekdays: {1, 2, 3, 4, 5, 6, 7},
        ).toJson(),
      );

    await tester.pumpWidget(
      app(const Scaffold(body: ReminderSyncWatcher()), [
        notificationServiceProvider.overrideWithValue(service),
        reminderSettingsStoreProvider.overrideWithValue(store),
        plannedSessionsProvider.overrideWith(
          (ref) => Stream.value(const <PlannedSession>[]),
        ),
        completedSessionsProvider.overrideWith(
          (ref) => Stream.value(const <WorkoutSessionSummary>[]),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();

    expect(service.replaced, isEmpty);
  });
}
