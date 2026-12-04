import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/goal.dart';
import '../../domain/goal_logic.dart';
import '../providers/goal_providers.dart';

/// Widget invisible placé dans la navigation principale : dès qu'un objectif
/// en cours atteint sa cible, il passe à « atteint » et l'utilisateur est prévenu.
class GoalWatcher extends ConsumerStatefulWidget {
  const GoalWatcher({super.key});

  @override
  ConsumerState<GoalWatcher> createState() => _GoalWatcherState();
}

class _GoalWatcherState extends ConsumerState<GoalWatcher> {
  /// Objectifs dont le passage à « atteint » est en cours d'écriture.
  final Set<String> _inFlight = {};

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<List<GoalEvaluation>>>(
      goalEvaluationsProvider,
      (previous, next) {
        final evaluations = next.value;
        if (evaluations != null) _check(evaluations);
      },
      fireImmediately: true,
    );
  }

  void _check(List<GoalEvaluation> evaluations) {
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    for (final e in evaluations) {
      if (!GoalLogic.shouldAutoComplete(e.goal, e.progress)) continue;
      if (!_inFlight.add(e.goal.id)) continue;

      unawaited(
        ref
            .read(goalRepositoryProvider)
            .setStatus(
              uid: uid,
              goalId: e.goal.id,
              status: GoalStatus.completed,
            )
            .then((_) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Objectif atteint : ${e.goal.title}')),
              );
            })
            .catchError((Object _) {
              // Nouvelle tentative au prochain recalcul.
              _inFlight.remove(e.goal.id);
            }),
      );
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
