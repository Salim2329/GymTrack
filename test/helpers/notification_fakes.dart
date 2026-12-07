import 'package:gymtrack/features/notifications/domain/reminder_planner.dart';
import 'package:gymtrack/features/notifications/domain/repositories/notification_service.dart';
import 'package:gymtrack/features/notifications/domain/repositories/reminder_settings_store.dart';

class FakeNotificationService implements NotificationService {
  bool enabled = false;
  bool grantOnRequest = true;
  int requestCount = 0;
  int testCount = 0;
  int cancelCount = 0;
  final List<List<ScheduledReminder>> replaced = [];

  @override
  Future<bool> areEnabled() async => enabled;

  @override
  Future<bool> requestPermission() async {
    requestCount++;
    if (grantOnRequest) enabled = true;
    return grantOnRequest;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async =>
      replaced.add(reminders);

  @override
  Future<void> cancelAll() async => cancelCount++;

  @override
  Future<void> showTest() async => testCount++;
}

class InMemoryReminderSettingsStore implements ReminderSettingsStore {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String uid) async => data[uid];

  @override
  Future<void> write(String uid, String json) async => data[uid] = json;
}
