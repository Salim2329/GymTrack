import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../exercises/domain/entities/exercise.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../progress/presentation/providers/progress_providers.dart';
import '../../domain/entities/goal.dart';
import '../providers/goal_providers.dart';

class GoalFormPage extends ConsumerStatefulWidget {
  const GoalFormPage({super.key, this.goalId});

  /// Null : nouvel objectif. Sinon : modification.
  final String? goalId;

  @override
  ConsumerState<GoalFormPage> createState() => _GoalFormPageState();
}

class _GoalFormPageState extends ConsumerState<GoalFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _targetController = TextEditingController();

  Goal? _existing;
  GoalType _type = GoalType.sessionsPerWeek;
  String? _exerciseId;
  String? _exerciseName;
  DateTime? _deadline;

  bool get _isEdit => widget.goalId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.goalId;
    if (id != null) {
      final goal = ref
          .read(goalsProvider)
          .value
          ?.where((g) => g.id == id)
          .firstOrNull;
      _existing = goal;
      if (goal != null) {
        _type = goal.type;
        _exerciseId = goal.exerciseId;
        _exerciseName = goal.exerciseName;
        _deadline = goal.deadline;
        _titleController.text = goal.title;
        _descriptionController.text = goal.description ?? '';
        _targetController.text = Formatters.decimal(
          goal.targetValue,
          digits: 2,
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  /// Poids de départ : dernière mesure, sinon poids du profil.
  double? _startWeight() =>
      ref.read(latestWeightKgProvider) ??
      ref.read(userProfileProvider).value?.currentWeightKg;

  Future<void> _pickExercise() async {
    final ids = await context.push<List<String>>(
      AppRoutes.exercisePicker,
      extra: true, // sélection d'un seul exercice
    );
    if (ids == null || ids.isEmpty || !mounted) return;
    final catalog = ref.read(allExercisesProvider).value ?? const <Exercise>[];
    final exercise = catalog.where((e) => e.id == ids.first).firstOrNull;
    setState(() {
      _exerciseId = ids.first;
      _exerciseName = exercise?.name;
    });
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline != null && !_deadline!.isBefore(today)
          ? _deadline!
          : today,
      firstDate: today,
      lastDate: DateTime(now.year + 5, now.month, now.day),
    );
    if (picked != null && mounted) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    if (_type.needsExercise && _exerciseId == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choisis un exercice pour cet objectif.')),
      );
      return;
    }

    final target = Validators.parseNumber(_targetController.text)!;
    double? startValue = _existing?.startValue;
    if (_type == GoalType.bodyWeight && !_isEdit) {
      startValue = _startWeight();
      if (startValue == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Ajoute d\'abord une mesure de poids (Stats → Corps).',
            ),
          ),
        );
        return;
      }
      if (startValue == target) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'La cible doit être différente de ton poids de départ.',
            ),
          ),
        );
        return;
      }
    }

    final description = _descriptionController.text.trim();
    final draft = GoalDraft(
      title: _titleController.text.trim(),
      description: description.isEmpty ? null : description,
      type: _type,
      exerciseId: _type.needsExercise ? _exerciseId : null,
      exerciseName: _type.needsExercise ? _exerciseName : null,
      targetValue: target,
      deadline: _deadline,
      startValue: startValue,
    );

    final controller = ref.read(goalControllerProvider.notifier);
    final ok = _isEdit
        ? await controller.edit(widget.goalId!, draft)
        : await controller.create(draft);

    if (!mounted) return;
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Objectif modifié.' : 'Objectif créé.'),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(goalControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  Future<void> _changeStatus(GoalStatus status) async {
    final ok = await ref
        .read(goalControllerProvider.notifier)
        .setStatus(widget.goalId!, status);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            status == GoalStatus.cancelled
                ? 'Objectif annulé.'
                : 'Objectif réactivé.',
          ),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(goalControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer cet objectif ?',
      message:
          '« ${_existing?.title ?? ''} » sera supprimé. Cette action est définitive.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final ok = await ref
        .read(goalControllerProvider.notifier)
        .delete(widget.goalId!);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Objectif supprimé.')),
      );
      context.pop();
    } else {
      final error = ref.read(goalControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(goalControllerProvider).isLoading;
    final title = _isEdit ? 'Modifier l\'objectif' : 'Nouvel objectif';

    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ref.watch(goalsProvider).isLoading
            ? const LoadingView()
            : const ErrorView(message: 'Objectif introuvable.'),
      );
    }

    final startWeight = _startWeight();
    final goal = _existing;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (_isEdit)
            PopupMenuButton<String>(
              onSelected: (value) {
                switch (value) {
                  case 'cancel':
                    _changeStatus(GoalStatus.cancelled);
                  case 'reopen':
                    _changeStatus(GoalStatus.inProgress);
                  case 'delete':
                    _delete();
                }
              },
              itemBuilder: (_) => [
                if (goal?.status == GoalStatus.inProgress)
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Text('Annuler l\'objectif'),
                  ),
                if (goal?.status != GoalStatus.inProgress)
                  const PopupMenuItem(
                    value: 'reopen',
                    child: Text('Réactiver'),
                  ),
                const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isEdit)
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Type d\'objectif',
                    ),
                    child: Text(_type.label, style: AppTextStyles.body),
                  )
                else
                  DropdownButtonFormField<GoalType>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'Type d\'objectif',
                    ),
                    items: [
                      for (final t in GoalType.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (value) => setState(() {
                      _type = value ?? GoalType.sessionsPerWeek;
                      _exerciseId = null;
                      _exerciseName = null;
                    }),
                  ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Titre',
                  controller: _titleController,
                  validator: (v) {
                    final empty = Validators.required(v, field: 'Le titre');
                    if (empty != null) return empty;
                    if (v!.trim().length > 80) {
                      return 'Le titre ne doit pas dépasser 80 caractères.';
                    }
                    return null;
                  },
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.flag_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (facultative)',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_type.needsExercise) ...[
                  const SizedBox(height: AppSpacing.md),
                  if (_isEdit)
                    InputDecorator(
                      decoration: const InputDecoration(labelText: 'Exercice'),
                      child: Text(
                        _exerciseName ?? 'Exercice supprimé',
                        style: AppTextStyles.body,
                      ),
                    )
                  else
                    SecondaryButton(
                      label: _exerciseName == null
                          ? 'Choisir un exercice'
                          : 'Exercice : $_exerciseName',
                      onPressed: _pickExercise,
                    ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Valeur cible (${_type.unit})',
                  controller: _targetController,
                  validator: Validators.requiredInRange(
                    field: 'La cible',
                    min: _type.min,
                    max: _type.max,
                    integer: _type.integer,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.track_changes,
                ),
                if (_type == GoalType.bodyWeight) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _isEdit
                        ? (goal?.startValue == null
                              ? 'Poids de départ inconnu.'
                              : 'Poids de départ : ${Formatters.weight(goal!.startValue!)}')
                        : (startWeight == null
                              ? 'Aucun poids connu : ajoute d\'abord une mesure de poids '
                                    '(Stats → Corps) pour pouvoir calculer ta progression.'
                              : 'Poids de départ : ${Formatters.weight(startWeight)} '
                                    '(ta dernière mesure).'),
                    style: AppTextStyles.caption,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: _deadline == null
                      ? 'Échéance (facultative)'
                      : 'Échéance : ${Formatters.date(_deadline!)}',
                  onPressed: _pickDeadline,
                ),
                if (_deadline != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() => _deadline = null),
                      child: const Text('Effacer l\'échéance'),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Enregistrer',
                  isLoading: isSaving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
