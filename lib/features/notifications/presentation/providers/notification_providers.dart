import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../planning/domain/planning_logic.dart';
import '../../../planning/presentation/providers/planning_providers.dart';
import '../../data/local_notification_service.dart';
import '../../data/shared_prefs_reminder_settings_store.dart';
import '../../domain/entities/reminder_settings.dart';
import '../../domain/reminder_planner.dart';
import '../../domain/repositories/notification_service.dart';
import '../../domain/repositories/reminder_settings_store.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);

final reminderSettingsStoreProvider = Provider<ReminderSettingsStore>(
  (ref) => SharedPrefsReminderSettingsStore(SharedPreferencesAsync()),
);

/// Autorisation actuelle du système (relue à chaque ouverture de l'écran).
final notificationsEnabledProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(notificationServiceProvider).areEnabled(),
);

class ReminderSettingsNotifier extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() async {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const ReminderSettings();

    final raw = await ref.read(reminderSettingsStoreProvider).read(user.uid);
    if (raw == null) return const ReminderSettings();
    try {
      return ReminderSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ReminderSettings();
    }
  }

  /// Applique une modification et l'enregistre localement.
  Future<void> apply(
    ReminderSettings Function(ReminderSettings s) change,
  ) async {
    final uid = ref.read(currentUserProvider)?.uid;
    final next = change(state.value ?? const ReminderSettings());
    state = AsyncData(next);
    if (uid == null) return;
    try {
      await ref
          .read(reminderSettingsStoreProvider)
          .write(uid, jsonEncode(next.toJson()));
    } catch (error) {
      debugPrint('Réglages de rappels non enregistrés : $error');
    }
  }
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
    );

/// Rappels à programmer (null : données pas encore chargées).
final reminderPlanProvider = Provider<List<ScheduledReminder>?>((ref) {
  final settings = ref.watch(reminderSettingsProvider).value;
  final planned = ref.watch(plannedSessionsProvider).value;
  final sessions = ref.watch(completedSessionsProvider).value;
  if (settings == null || planned == null || sessions == null) return null;

  final now = DateTime.now();
  final trainedToday = sessions.any(
    (s) => PlanningLogic.sameDay(s.startedAt, now),
  );
  return ReminderPlanner.plan(
    settings: settings,
    planned: planned,
    now: now,
    trainedToday: trainedToday,
  );
});
