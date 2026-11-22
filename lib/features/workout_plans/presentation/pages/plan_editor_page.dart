import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../exercises/domain/entities/exercise.dart';
import '../../../exercises/presentation/providers/exercise_providers.dart';
import '../../domain/entities/workout_plan.dart';
import '../../domain/plan_logic.dart';
import '../providers/workout_plan_providers.dart';
import '../widgets/plan_exercise_sheet.dart';

class _EditorItem {
  _EditorItem(this.data);

  final Key key = UniqueKey();
  PlanExercise data;
}

class PlanEditorPage extends ConsumerStatefulWidget {
  const PlanEditorPage({super.key, this.planId});

  /// Null : création. Sinon : modification du programme.
  final String? planId;

  @override
  ConsumerState<PlanEditorPage> createState() => _PlanEditorPageState();
}

class _PlanEditorPageState extends ConsumerState<PlanEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  GoalType _goal = GoalType.general;
  final List<_EditorItem> _items = [];
  Set<String> _originalIds = {};
  late bool _initialized = widget.planId == null;

  bool get _isEdit => widget.planId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _initialize(WorkoutPlan plan, List<PlanExercise> items) {
    _nameController.text = plan.name;
    _descriptionController.text = plan.description ?? '';
    _goal = plan.goalType;
    _items
      ..clear()
      ..addAll(items.map(_EditorItem.new));
    _originalIds = {
      for (final item in items)
        if (item.id != null) item.id!,
    };
    _initialized = true;
  }

  Future<void> _addExercises() async {
    final ids = await context.push<List<String>>(AppRoutes.exercisePicker);
    if (ids == null || ids.isEmpty || !mounted) return;
    setState(() {
      _items.addAll(ids.map((id) => _EditorItem(PlanExercise(exerciseId: id))));
    });
  }

  Future<void> _editItem(int index, String name) async {
    final updated = await showPlanExerciseSheet(
      context,
      exerciseName: name,
      initial: _items[index].data,
    );
    if (updated == null || !mounted) return;
    setState(() => _items[index].data = updated);
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_items.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Ajoute au moins un exercice.')),
      );
      return;
    }

    final description = _descriptionController.text.trim();
    final draft = PlanDraft(
      name: _nameController.text.trim(),
      goalType: _goal,
      description: description.isEmpty ? null : description,
    );
    final exercises = [for (final item in _items) item.data];
    final controller = ref.read(workoutPlanControllerProvider.notifier);

    final ok = _isEdit
        ? await controller.edit(
            widget.planId!,
            draft,
            exercises,
            PlanLogic.removedIds(originalIds: _originalIds, current: exercises),
          )
        : await controller.create(draft, exercises);

    if (!mounted) return;
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Programme modifié.' : 'Programme créé.'),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(workoutPlanControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEdit ? 'Modifier le programme' : 'Nouveau programme';

    if (!_initialized) {
      final id = widget.planId!;
      final planAsync = ref.watch(planByIdProvider(id));
      final itemsAsync = ref.watch(planExercisesProvider(id));
      final error = planAsync.error ?? itemsAsync.error;

      if (error != null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ErrorView(message: Failure.from(error).message),
        );
      }
      if (planAsync.hasValue && planAsync.value == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: const ErrorView(message: 'Programme introuvable.'),
        );
      }
      if (planAsync.value == null || !itemsAsync.hasValue) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: const LoadingView(),
        );
      }
      _initialize(planAsync.value!, itemsAsync.requireValue);
    }

    final isSaving = ref.watch(workoutPlanControllerProvider).isLoading;
    final catalog = ref.watch(allExercisesProvider).value ?? const <Exercise>[];
    final byId = {for (final e in catalog) e.id: e};

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Nom du programme',
                  controller: _nameController,
                  validator: (v) {
                    final empty = Validators.required(v, field: 'Le nom');
                    if (empty != null) return empty;
                    if (v!.trim().length > 60) {
                      return 'Le nom ne doit pas dépasser 60 caractères.';
                    }
                    return null;
                  },
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.event_note,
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
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<GoalType>(
                  initialValue: _goal,
                  decoration: const InputDecoration(labelText: 'Objectif'),
                  items: [
                    for (final g in GoalType.values)
                      DropdownMenuItem(value: g, child: Text(g.label)),
                  ],
                  onChanged: (v) => _goal = v ?? GoalType.general,
                ),
                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  title: 'Exercices (${_items.length})',
                  actionLabel: 'Ajouter',
                  onAction: _addExercises,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_items.isEmpty)
                  const Text(
                    'Aucun exercice pour l\'instant. Utilise « Ajouter » pour '
                    'en choisir dans la bibliothèque.',
                    style: AppTextStyles.caption,
                  )
                else
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    itemCount: _items.length,
                    onReorderItem: _reorder,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final name =
                          byId[item.data.exerciseId]?.name ??
                          'Exercice supprimé';
                      final d = item.data;
                      return Card(
                        key: item.key,
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          onTap: () => _editItem(index, name),
                          leading: ReorderableDragStartListener(
                            index: index,
                            child: const SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                          title: Text(name),
                          subtitle: Text(
                            '${d.targetSets} × ${d.targetReps} · '
                            'repos ${Formatters.restTime(d.restSeconds)}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Retirer $name',
                            icon: const Icon(Icons.close),
                            onPressed: () =>
                                setState(() => _items.removeAt(index)),
                          ),
                        ),
                      );
                    },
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
