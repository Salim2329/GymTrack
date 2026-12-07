import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/features/notifications/domain/entities/reminder_settings.dart';
import 'package:gymtrack/features/notifications/domain/reminder_planner.dart';
import 'package:gymtrack/features/planning/domain/entities/planned_session.dart';

// Mercredi 2 décembre 2026, 10 h. Fenêtre : du 2 au 15 décembre.
final now = DateTime(2026, 12, 2, 10);

PlannedSession planned(DateTime at, {bool reminder = true, String id = 'a'}) =>
    PlannedSession(
      id: id,
      planId: 'p1',
      planName: 'Push Day',
      scheduledAt: at,
      reminderEnabled: reminder,
    );

List<ScheduledReminder> plan(
  ReminderSettings settings, {
  List<PlannedSession> planned = const [],
  bool trainedToday = false,
}) => ReminderPlanner.plan(
  settings: settings,
  planned: planned,
  now: now,
  trainedToday: trainedToday,
);

void main() {
  group('rappel d\'entraînement', () {
    const settings = ReminderSettings(
      workoutEnabled: true,
      workoutMinutes: 18 * 60,
      workoutWeekdays: {1, 3, 5}, // lundi, mercredi, vendredi
    );

    test('programme les jours choisis sur 14 jours', () {
      final days = plan(settings).map((r) => r.at).toList();
      expect(days, [
        DateTime(2026, 12, 2, 18), // mercredi
        DateTime(2026, 12, 4, 18), // vendredi
        DateTime(2026, 12, 7, 18), // lundi
        DateTime(2026, 12, 9, 18),
        DateTime(2026, 12, 11, 18),
        DateTime(2026, 12, 14, 18),
      ]);
    });

    test('rien quand le rappel est désactivé', () {
      expect(plan(settings.copyWith(workoutEnabled: false)), isEmpty);
    });

    test('séance déjà faite aujourd\'hui : pas de rappel aujourd\'hui', () {
      final reminders = plan(settings, trainedToday: true);
      expect(reminders.first.at, DateTime(2026, 12, 4, 18));
      expect(reminders, hasLength(5));
    });

    test('heure déjà passée aujourd\'hui : ignorée', () {
      final reminders = plan(settings.copyWith(workoutMinutes: 9 * 60));
      expect(reminders.first.at, DateTime(2026, 12, 4, 9));
    });

    test('la fenêtre est limitée à 14 jours', () {
      final all = plan(
        settings.copyWith(workoutWeekdays: {1, 2, 3, 4, 5, 6, 7}),
      );
      expect(all, hasLength(14));
      expect(all.last.at, DateTime(2026, 12, 15, 18));
    });
  });

  group('rappel de mesures', () {
    test('un rappel par semaine, le jour choisi', () {
      final reminders = plan(
        const ReminderSettings(
          measurementEnabled: true,
          measurementWeekday: 1, // lundi
          measurementMinutes: 8 * 60,
        ),
      );
      expect(reminders.map((r) => r.at), [
        DateTime(2026, 12, 7, 8),
        DateTime(2026, 12, 14, 8),
      ]);
    });
  });

  group('séances planifiées', () {
    test('rappel 30 minutes avant', () {
      final reminders = plan(
        const ReminderSettings(),
        planned: [planned(DateTime(2026, 12, 3, 18))],
      );
      expect(reminders, hasLength(1));
      expect(reminders.single.at, DateTime(2026, 12, 3, 17, 30));
      expect(reminders.single.title, contains('Push Day'));
      expect(reminders.single.body, contains('18:00'));
    });

    test('le délai choisi s\'applique', () {
      final reminders = plan(
        const ReminderSettings(plannedLeadMinutes: 60),
        planned: [planned(DateTime(2026, 12, 3, 18))],
      );
      expect(reminders.single.at, DateTime(2026, 12, 3, 17));
    });

    test('rappel désactivé sur la séance : rien', () {
      expect(
        plan(
          const ReminderSettings(),
          planned: [planned(DateTime(2026, 12, 3, 18), reminder: false)],
        ),
        isEmpty,
      );
    });

    test('séance passée ou trop proche pour prévenir : ignorée', () {
      expect(
        plan(
          const ReminderSettings(),
          planned: [
            planned(DateTime(2026, 12, 1, 18), id: 'passée'),
            planned(
              DateTime(2026, 12, 2, 10, 20),
              id: 'trop proche',
            ), // 9 h 50 < 10 h
          ],
        ),
        isEmpty,
      );
    });
  });

  group('ensemble', () {
    test('identifiants uniques et ordre chronologique', () {
      final reminders = plan(
        const ReminderSettings(
          workoutEnabled: true,
          workoutWeekdays: {1, 2, 3, 4, 5, 6, 7},
          measurementEnabled: true,
        ),
        planned: [planned(DateTime(2026, 12, 5, 12))],
      );
      final ids = reminders.map((r) => r.id).toList();
      expect(ids.toSet().length, ids.length);
      for (var i = 1; i < reminders.length; i++) {
        expect(reminders[i].at.isBefore(reminders[i - 1].at), isFalse);
      }
    });

    test(
      'au plus ${ReminderPlanner.maxPending} rappels (limite iOS de 64)',
      () {
        final many = [
          for (var i = 0; i < 80; i++)
            planned(
              DateTime(2026, 12, 3).add(Duration(hours: i + 12)),
              id: 'p$i',
            ),
        ];
        expect(
          plan(const ReminderSettings(), planned: many),
          hasLength(ReminderPlanner.maxPending),
        );
      },
    );
  });

  group('réglages', () {
    test('sérialisation JSON : aller-retour', () {
      const settings = ReminderSettings(
        workoutEnabled: true,
        workoutMinutes: 7 * 60 + 30,
        workoutWeekdays: {2, 4},
        plannedLeadMinutes: 60,
        measurementEnabled: true,
        measurementWeekday: 6,
        measurementMinutes: 9 * 60,
      );
      final restored = ReminderSettings.fromJson(settings.toJson());
      expect(restored.workoutMinutes, 450);
      expect(restored.workoutWeekdays, {2, 4});
      expect(restored.plannedLeadMinutes, 60);
      expect(restored.measurementWeekday, 6);
    });

    test(
      'lecture tolérante : valeurs invalides remplacées par les défauts',
      () {
        final settings = ReminderSettings.fromJson({
          'workoutEnabled': true,
          'workoutMinutes': 5000, // hors plage
          'workoutWeekdays': [0, 9, 'x'], // aucun jour valide
          'plannedLeadMinutes': 45, // pas une option
          'measurementWeekday': 12,
        });
        expect(settings.workoutEnabled, isTrue);
        expect(settings.workoutMinutes, 18 * 60);
        expect(settings.workoutWeekdays, {1, 3, 5});
        expect(settings.plannedLeadMinutes, 30);
        expect(settings.measurementWeekday, 1);
      },
    );
  });
}
