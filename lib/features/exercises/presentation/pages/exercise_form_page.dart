import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_category.dart';
import '../providers/exercise_providers.dart';

class ExerciseFormPage extends ConsumerStatefulWidget {
  const ExerciseFormPage({super.key, this.exerciseId});

  /// Null : création. Sinon : modification d'un exercice personnalisé.
  final String? exerciseId;

  @override
  ConsumerState<ExerciseFormPage> createState() => _ExerciseFormPageState();
}

class _ExerciseFormPageState extends ConsumerState<ExerciseFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _instructionsController;

  Exercise? _existing;
  String? _categoryId;
  late Equipment _equipment;
  late Difficulty _difficulty;
  final Set<String> _secondary = {};

  bool get _isEdit => widget.exerciseId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.exerciseId;
    _existing = id == null
        ? null
        : ref
              .read(allExercisesProvider)
              .value
              ?.where((e) => e.id == id)
              .firstOrNull;

    _nameController = TextEditingController(text: _existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: _existing?.description ?? '',
    );
    _instructionsController = TextEditingController(
      text: _existing?.instructions.join('\n') ?? '',
    );
    _categoryId = _existing?.categoryId;
    _equipment = _existing?.equipment ?? Equipment.bodyweight;
    _difficulty = _existing?.difficulty ?? Difficulty.beginner;
    _secondary.addAll(_existing?.secondaryMuscles ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final instructions = _instructionsController.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final description = _descriptionController.text.trim();
    final draft = ExerciseDraft(
      name: _nameController.text.trim(),
      categoryId: _categoryId!,
      equipment: _equipment,
      difficulty: _difficulty,
      secondaryMuscles: _secondary.toList(),
      description: description.isEmpty ? null : description,
      instructions: instructions,
    );

    final controller = ref.read(exerciseControllerProvider.notifier);
    final ok = _isEdit
        ? await controller.edit(widget.exerciseId!, draft)
        : await controller.create(draft);

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Exercice modifié.' : 'Exercice créé.'),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(exerciseControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(exerciseControllerProvider).isLoading;
    final categoriesAsync = ref.watch(categoriesProvider);
    final title = _isEdit ? "Modifier l'exercice" : 'Nouvel exercice';

    if (_isEdit && (_existing == null || !_existing!.isCustom)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const ErrorView(message: 'Exercice introuvable.'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: categoriesAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: Failure.from(error).message,
          onRetry: () => ref.invalidate(categoriesProvider),
        ),
        data: (categories) => _buildForm(categories, isLoading),
      ),
    );
  }

  Widget _buildForm(List<ExerciseCategory> categories, bool isLoading) {
    final selectedCategory = categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : null;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: "Nom de l'exercice",
                controller: _nameController,
                validator: (v) {
                  final empty = Validators.required(v, field: 'Le nom');
                  if (empty != null) return empty;
                  if (v!.trim().length > 80) {
                    return 'Le nom ne doit pas dépasser 80 caractères.';
                  }
                  return null;
                },
                textInputAction: TextInputAction.next,
                prefixIcon: Icons.fitness_center,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: [
                  for (final c in categories)
                    DropdownMenuItem(value: c.id, child: Text(c.displayName)),
                ],
                validator: (v) => v == null ? 'Choisis une catégorie.' : null,
                onChanged: (value) => setState(() {
                  _categoryId = value;
                  _secondary.remove(value);
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<Equipment>(
                initialValue: _equipment,
                decoration: const InputDecoration(labelText: 'Équipement'),
                items: [
                  for (final e in Equipment.values)
                    DropdownMenuItem(value: e, child: Text(e.label)),
                ],
                onChanged: (v) => _equipment = v ?? Equipment.other,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<Difficulty>(
                initialValue: _difficulty,
                decoration: const InputDecoration(labelText: 'Difficulté'),
                items: [
                  for (final d in Difficulty.values)
                    DropdownMenuItem(value: d, child: Text(d.label)),
                ],
                onChanged: (v) => _difficulty = v ?? Difficulty.beginner,
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Muscles secondaires (facultatif)',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final c in categories.where((c) => c.id != _categoryId))
                    FilterChip(
                      label: Text(c.displayName),
                      selected: _secondary.contains(c.id),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _secondary.add(c.id);
                        } else {
                          _secondary.remove(c.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (facultative)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _instructionsController,
                minLines: 4,
                maxLines: 10,
                decoration: const InputDecoration(
                  labelText: "Instructions (une étape par ligne)",
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Enregistrer',
                isLoading: isLoading,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
