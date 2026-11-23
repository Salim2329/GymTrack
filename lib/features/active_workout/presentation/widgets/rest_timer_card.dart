import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/session_logic.dart';
import '../providers/active_workout_providers.dart';

class RestTimerCard extends ConsumerWidget {
  const RestTimerCard({super.key, required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(tickProvider).value ?? DateTime.now();
    final remaining = SessionLogic.restRemaining(session, now);
    if (remaining == null) return const SizedBox.shrink();

    final seconds = (remaining.inMilliseconds / 1000).ceil();
    final finished = remaining == Duration.zero;
    final notifier = ref.read(activeSessionProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(
              finished ? 'Repos terminé' : 'Repos',
              style: AppTextStyles.caption,
            ),
            Text(
              Formatters.minutesSeconds(seconds),
              style: AppTextStyles.headline.copyWith(
                fontSize: 36,
                color: finished ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (finished)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: notifier.skipRest,
                  child: const Text('OK'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => notifier.adjustRest(-15),
                      child: const Text('−15 s'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => notifier.adjustRest(15),
                      child: const Text('+15 s'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: notifier.skipRest,
                      child: const Text('Passer'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
