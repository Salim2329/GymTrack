import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';
import '../../../workout_plans/domain/entities/workout_plan.dart';
import '../../../workout_plans/presentation/providers/workout_plan_providers.dart';
import '../../domain/entities/planned_session.dart';
import '../../domain/planning_logic.dart';
import '../providers/planning_providers.dart';

class PlannedSessionFormPage extends ConsumerStatefulWidget {
  const PlannedSessionFormPage({super.key, this.plannedId, this.initialDate});

  /// Null : nouvelle séance planifiée. Sinon : modification.
  final String? plannedId;

  /// Jour présélectionné à la création.
  final DateTime? initialDate;

  @override
  ConsumerState<PlannedSessionFormPage> createState() =>
      _PlannedSessionFormPageState();
}

class _PlannedSessionFormPageState
    extends ConsumerState<PlannedSessionFormPage> {
  final _formKey = GlobalKey<FormState>();
  PlannedSession? _existing;
  String? _planId;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _reminder;

  bool get _isEdit => widget.plannedId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.plannedId;
    if (id != null) {
      _existing = ref
          .read(plannedSessionsProvider)
          .value
          ?.where((p) => p.id == id)
          .firstOrNull;
    }
    final existing = _existing;
    _planId = existing?.planId;
    _date = PlanningLogic.dateOnly(
      existing?.scheduledAt ?? widget.initialDate ?? DateTime.now(),
    );
    _time = existing == null
        ? const TimeOfDay(hour: 18, minute: 0)
        : TimeOfDay.fromDateTime(existing.scheduledAt);
    _reminder = existing?.reminderEnabled ?? true;
  }

  Future<void> _pickDate() async {
    final today = PlanningLogic.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: DateTime(today.year + 2, today.month, today.day),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    final plans = ref.read(plansProvider).value ?? const <WorkoutPlan>[];
    final plan = plans.where((p) => p.id == _planId).firstOrNull;
    final draft = PlannedSessionDraft(
      planId: _planId!,
      planName: plan?.name ?? _existing?.planName ?? 'Séance',
      scheduledAt: DateTime(
        _date.year,
        _date.month,
        _date.day,
        _time.hour,
        _time.minute,
      ),
      reminderEnabled: _reminder,
    );

    if (_reminder) {
      // La séance est enregistrée même si les notifications sont refusées.
      try {
        final service = ref.read(notificationServiceProvider);
        if (!await service.areEnabled() && !await service.requestPermission()) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Notifications refusées : le rappel ne sera pas envoyé. '
                'Autorise-les dans les réglages du téléphone.',
              ),
            ),
          );
        }
      } catch (_) {}
    }
    if (!mounted) return;

    final controller = ref.read(plannedSessionControllerProvider.notifier);
    final ok = _isEdit
        ? await controller.edit(widget.plannedId!, draft)
        : await controller.create(draft);

    if (!mounted) return;
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Séance modifiée.' : 'Séance planifiée.'),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(plannedSessionControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer cette séance planifiée ?',
      message: 'Elle sera retirée du calendrier, ainsi que son rappel.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final ok = await ref
        .read(plannedSessionControllerProvider.notifier)
        .delete(widget.plannedId!);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Séance planifiée supprimée.')),
      );
      context.pop();
    } else {
      final error = ref.read(plannedSessionControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(plannedSessionControllerProvider).isLoading;
    final title = _isEdit
        ? 'Modifier la séance planifiée'
        : 'Planifier une séance';

    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ref.watch(plannedSessionsProvider).isLoading
            ? const LoadingView()
            : const ErrorView(message: 'Séance planifiée introuvable.'),
      );
    }

    final plansAsync = ref.watch(plansProvider);
    final activePlans = (plansAsync.value ?? const <WorkoutPlan>[])
        .where((p) => p.isActive)
        .toList();

    // Si le programme de la séance a été archivé ou supprimé, on garde son nom.
    final items = <DropdownMenuItem<String>>[
      for (final p in activePlans)
        DropdownMenuItem(value: p.id, child: Text(p.name)),
      if (_existing != null &&
          !activePlans.any((p) => p.id == _existing!.planId))
        DropdownMenuItem(
          value: _existing!.planId,
          child: Text(_existing!.planName),
        ),
    ];
    final selectedPlan = items.any((i) => i.value == _planId) ? _planId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Supprimer la séance planifiée',
              icon: const Icon(Icons.delete_outline),
              onPressed: isSaving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: plansAsync.isLoading && items.isEmpty
            ? const LoadingView()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (items.isEmpty)
                        const Text(
                          'Crée d\'abord un programme (onglet Workout) pour '
                          'pouvoir planifier une séance.',
                          style: AppTextStyles.caption,
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: selectedPlan,
                          decoration: const InputDecoration(
                            labelText: 'Programme',
                          ),
                          items: items,
                          validator: (v) =>
                              v == null ? 'Choisis un programme.' : null,
                          onChanged: (v) => _planId = v,
                        ),
                      const SizedBox(height: AppSpacing.md),
                      SecondaryButton(
                        label: 'Date : ${Formatters.date(_date)}',
                        onPressed: _pickDate,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SecondaryButton(
                        label:
                            'Heure : ${Formatters.minutesToClock(_time.hour * 60 + _time.minute)}',
                        onPressed: _pickTime,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Me rappeler avant la séance'),
                        subtitle: const Text(
                          'Le délai se règle dans Profil → Notifications.',
                        ),
                        value: _reminder,
                        onChanged: (v) => setState(() => _reminder = v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PrimaryButton(
                        label: 'Enregistrer',
                        isLoading: isSaving,
                        onPressed: items.isEmpty ? null : _save,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
