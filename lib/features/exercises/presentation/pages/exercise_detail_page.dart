import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/exercise.dart';
import '../providers/exercise_providers.dart';
import '../widgets/favorite_button.dart';

class ExerciseDetailPage extends ConsumerWidget {
  const ExerciseDetailPage({super.key, required this.exerciseId});

  final String exerciseId;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Exercise exercise,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer cet exercice ?',
      message:
          'Il sera retiré de ta bibliothèque et de tes favoris. Dans tes '
          'programmes, il apparaîtra comme « Exercice supprimé ».',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final ok = await ref
        .read(exerciseControllerProvider.notifier)
        .delete(exercise.id);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Exercice supprimé.')),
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
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allExercisesProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final categoryNames = {for (final c in categories) c.id: c.displayName};
    final user = ref.watch(currentUserProvider);
    final isBusy = ref.watch(exerciseControllerProvider).isLoading;

    if (isBusy) {
      return const Scaffold(body: LoadingView());
    }

    return all.when(
      loading: () => Scaffold(appBar: AppBar(), body: const LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(message: Failure.from(error).message),
      ),
      data: (list) {
        final exercise = list.where((e) => e.id == exerciseId).firstOrNull;
        if (exercise == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const ErrorView(message: 'Exercice introuvable.'),
          );
        }
        final isOwner = exercise.isCustom && exercise.ownerId == user?.uid;
        final secondary = exercise.secondaryMuscles
            .map((id) => categoryNames[id] ?? id)
            .join(', ');

        return Scaffold(
          appBar: AppBar(
            actions: [
              FavoriteButton(exerciseId: exercise.id),
              if (isOwner)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      context.push(AppRoutes.exerciseEdit(exercise.id));
                    } else {
                      _delete(context, ref, exercise);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Modifier')),
                    PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                  ],
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(exercise.name, style: AppTextStyles.headline),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  Chip(
                    label: Text(
                      categoryNames[exercise.categoryId] ?? exercise.categoryId,
                    ),
                  ),
                  Chip(label: Text(exercise.difficulty.label)),
                  Chip(label: Text(exercise.equipment.label)),
                  if (exercise.isCustom) const Chip(label: Text('Perso')),
                ],
              ),
              if (exercise.imageUrl != null) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Image.network(
                    exercise.imageUrl!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
              if (secondary.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const Text('Muscles secondaires', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.xs),
                Text(secondary, style: AppTextStyles.body),
              ],
              if (exercise.description != null &&
                  exercise.description!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const Text('Description', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.xs),
                Text(exercise.description!, style: AppTextStyles.body),
              ],
              if (exercise.instructions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const Text('Instructions', style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < exercise.instructions.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${i + 1}.',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            exercise.instructions[i],
                            style: AppTextStyles.body,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
