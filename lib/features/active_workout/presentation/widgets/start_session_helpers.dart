import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../providers/active_workout_providers.dart';

/// Si une séance est déjà en cours, propose de la reprendre et retourne true :
/// l'appelant ne doit alors pas en démarrer une autre.
Future<bool> offerResumeIfActive(BuildContext context, WidgetRef ref) async {
  final active = await ref.read(activeSessionProvider.future);
  if (active == null) return false;
  if (!context.mounted) return true;

  final resume = await ConfirmDialog.show(
    context,
    title: 'Une séance est en cours',
    message:
        'Termine ou abandonne « ${active.name} » avant d\'en démarrer une autre.',
    confirmLabel: 'Reprendre',
  );
  if (resume && context.mounted) context.push(AppRoutes.activeWorkout);
  return true;
}
