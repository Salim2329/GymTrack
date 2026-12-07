import '../reminder_planner.dart';

abstract interface class NotificationService {
  /// Les notifications sont-elles autorisées par le système ?
  Future<bool> areEnabled();

  /// Affiche la demande d'autorisation du système (si possible).
  Future<bool> requestPermission();

  /// Remplace toutes les notifications programmées par [reminders].
  Future<void> replaceAll(List<ScheduledReminder> reminders);

  Future<void> cancelAll();

  Future<void> showTest();
}
