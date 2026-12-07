import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/entities/reminder_settings.dart';
import '../providers/notification_providers.dart';

class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState
    extends ConsumerState<NotificationSettingsPage> {
  ReminderSettingsNotifier get _notifier =>
      ref.read(reminderSettingsProvider.notifier);

  /// Vérifie l'autorisation, en la demandant si nécessaire.
  Future<bool> _ensurePermission() async {
    final service = ref.read(notificationServiceProvider);
    try {
      if (await service.areEnabled()) return true;
      final granted = await service.requestPermission();
      ref.invalidate(notificationsEnabledProvider);
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications refusées. Autorise-les dans les réglages du '
              'téléphone (Applications → GymTrack → Notifications).',
            ),
          ),
        );
      }
      return granted;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Failure.from(error).message)));
      }
      return false;
    }
  }

  Future<int?> _pickTime(int currentMinutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinutes ~/ 60,
        minute: currentMinutes % 60,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _setWorkoutEnabled(bool value) async {
    if (value && !await _ensurePermission()) return;
    if (!mounted) return;
    await _notifier.apply((s) => s.copyWith(workoutEnabled: value));
  }

  Future<void> _setMeasurementEnabled(bool value) async {
    if (value && !await _ensurePermission()) return;
    if (!mounted) return;
    await _notifier.apply((s) => s.copyWith(measurementEnabled: value));
  }

  Future<void> _sendTest() async {
    if (!await _ensurePermission() || !mounted) return;
    try {
      await ref.read(notificationServiceProvider).showTest();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Failure.from(error).message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(reminderSettingsProvider);
    final permission = ref.watch(notificationsEnabledProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: settingsAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: Failure.from(error).message,
          onRetry: () => ref.invalidate(reminderSettingsProvider),
        ),
        data: (s) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(
                      permission == true
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        permission == true
                            ? 'Notifications autorisées'
                            : 'Notifications désactivées pour GymTrack. '
                                  'Autorise-les pour recevoir tes rappels.',
                        style: AppTextStyles.body,
                      ),
                    ),
                    if (permission != true)
                      TextButton(
                        onPressed: _ensurePermission,
                        child: const Text('Autoriser'),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rappel d\'entraînement'),
                      subtitle: const Text('Un rappel aux jours choisis.'),
                      value: s.workoutEnabled,
                      onChanged: _setWorkoutEnabled,
                    ),
                    if (s.workoutEnabled) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Heure'),
                        trailing: Text(
                          Formatters.minutesToClock(s.workoutMinutes),
                          style: AppTextStyles.title,
                        ),
                        onTap: () async {
                          final minutes = await _pickTime(s.workoutMinutes);
                          if (minutes != null && mounted) {
                            await _notifier.apply(
                              (v) => v.copyWith(workoutMinutes: minutes),
                            );
                          }
                        },
                      ),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (var day = 1; day <= 7; day++)
                            FilterChip(
                              label: Text(Formatters.weekdayShort(day)),
                              selected: s.workoutWeekdays.contains(day),
                              onSelected: (selected) {
                                final days = {...s.workoutWeekdays};
                                if (selected) {
                                  days.add(day);
                                } else if (days.length > 1) {
                                  days.remove(day); // au moins un jour
                                }
                                _notifier.apply(
                                  (v) => v.copyWith(workoutWeekdays: days),
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Séances planifiées',
                      style: AppTextStyles.title,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Les rappels se choisissent séance par séance, dans le '
                      'calendrier. Ici, tu règles le délai avant le début.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final minutes in ReminderSettings.leadOptions)
                          ChoiceChip(
                            label: Text(
                              minutes == 60
                                  ? '1 h avant'
                                  : '$minutes min avant',
                            ),
                            selected: s.plannedLeadMinutes == minutes,
                            onSelected: (_) => _notifier.apply(
                              (v) => v.copyWith(plannedLeadMinutes: minutes),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rappel de mesures'),
                      subtitle: const Text(
                        'Un rappel par semaine pour noter ton poids.',
                      ),
                      value: s.measurementEnabled,
                      onChanged: _setMeasurementEnabled,
                    ),
                    if (s.measurementEnabled) ...[
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (var day = 1; day <= 7; day++)
                            ChoiceChip(
                              label: Text(Formatters.weekdayShort(day)),
                              selected: s.measurementWeekday == day,
                              onSelected: (_) => _notifier.apply(
                                (v) => v.copyWith(measurementWeekday: day),
                              ),
                            ),
                        ],
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Heure du rappel de mesures'),
                        trailing: Text(
                          Formatters.minutesToClock(s.measurementMinutes),
                          style: AppTextStyles.title,
                        ),
                        onTap: () async {
                          final minutes = await _pickTime(s.measurementMinutes);
                          if (minutes != null && mounted) {
                            await _notifier.apply(
                              (v) => v.copyWith(measurementMinutes: minutes),
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SecondaryButton(
              label: 'Envoyer une notification de test',
              onPressed: _sendTest,
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Les rappels sont programmés pour les 14 prochains jours et '
              'mis à jour à chaque ouverture de l\'application. Sur certains '
              'téléphones, le mode économie d\'énergie peut retarder ou '
              'bloquer les notifications.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}
