import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failure.dart';
import '../providers/exercise_providers.dart';

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite =
        ref.watch(favoriteIdsProvider).value?.contains(exerciseId) ?? false;

    return IconButton(
      tooltip: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
      icon: Icon(
        isFavorite ? Icons.star : Icons.star_border,
        color: isFavorite ? AppColors.primary : null,
      ),
      onPressed: () async {
        try {
          await ref
              .read(favoriteActionsProvider)
              .toggle(exerciseId, isFavorite: !isFavorite);
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(Failure.from(error).message)),
            );
          }
        }
      },
    );
  }
}
