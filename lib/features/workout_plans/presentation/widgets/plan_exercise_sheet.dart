import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/workout_plan.dart';

/// Feuille de modification des séries, répétitions, repos et notes.
Future<PlanExercise?> showPlanExerciseSheet(
  BuildContext context, {
  required String exerciseName,
  required PlanExercise initial,
}) {
  return showModalBottomSheet<PlanExercise>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) =>
        _PlanExerciseSheet(exerciseName: exerciseName, initial: initial),
  );
}

class _PlanExerciseSheet extends StatefulWidget {
  const _PlanExerciseSheet({required this.exerciseName, required this.initial});

  final String exerciseName;
  final PlanExercise initial;

  @override
  State<_PlanExerciseSheet> createState() => _PlanExerciseSheetState();
}

class _PlanExerciseSheetState extends State<_PlanExerciseSheet> {
  late int _sets = widget.initial.targetSets;
  late int _reps = widget.initial.targetReps;
  late int _rest = widget.initial.restSeconds;
  late final TextEditingController _notes = TextEditingController(
    text: widget.initial.notes ?? '',
  );

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    final notes = _notes.text.trim();
    Navigator.of(context).pop(
      widget.initial.copyWith(
        targetSets: _sets,
        targetReps: _reps,
        restSeconds: _rest,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.exerciseName, style: AppTextStyles.title),
              const SizedBox(height: AppSpacing.md),
              _StepperRow(
                label: 'Séries',
                value: '$_sets',
                onMinus: _sets > 1 ? () => setState(() => _sets--) : null,
                onPlus: _sets < 20 ? () => setState(() => _sets++) : null,
              ),
              _StepperRow(
                label: 'Répétitions',
                value: '$_reps',
                onMinus: _reps > 1 ? () => setState(() => _reps--) : null,
                onPlus: _reps < 100 ? () => setState(() => _reps++) : null,
              ),
              _StepperRow(
                label: 'Repos',
                value: Formatters.restTime(_rest),
                onMinus: _rest > 0
                    ? () => setState(() => _rest = _rest - 15)
                    : null,
                onPlus: _rest < 600
                    ? () => setState(() => _rest = _rest + 15)
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _notes,
                maxLength: 200,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (facultatif)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(label: 'Valider', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.body)),
          IconButton(
            tooltip: 'Diminuer : $label',
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: onMinus,
          ),
          SizedBox(
            width: 72,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: AppTextStyles.title,
            ),
          ),
          IconButton(
            tooltip: 'Augmenter : $label',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: onPlus,
          ),
        ],
      ),
    );
  }
}
