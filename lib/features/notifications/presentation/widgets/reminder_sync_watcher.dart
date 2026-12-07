import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../../domain/reminder_planner.dart';
import '../providers/notification_providers.dart';

/// Widget invisible : reprogramme les notifications dès que les réglages, les
/// séances planifiées ou les séances terminées changent, et au lancement.
class ReminderSyncWatcher extends ConsumerStatefulWidget {
  const ReminderSyncWatcher({super.key});

  @override
  ConsumerState<ReminderSyncWatcher> createState() =>
      _ReminderSyncWatcherState();
}

class _ReminderSyncWatcherState extends ConsumerState<ReminderSyncWatcher> {
  Timer? _debounce;
  String? _lastSignature;
  String? _pendingSignature;

  @override
  void initState() {
    super.initState();
    ref.listenManual<List<ScheduledReminder>?>(
      reminderPlanProvider,
      (previous, next) => _onPlan(next),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onPlan(List<ScheduledReminder>? plan) {
    if (plan == null) return;
    final signature = plan
        .map(
          (r) => '${r.id}|${r.at.millisecondsSinceEpoch}|${r.title}|${r.body}',
        )
        .join(';');
    if (signature == _lastSignature || signature == _pendingSignature) return;

    _pendingSignature = signature;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () async {
      try {
        final service = ref.read(notificationServiceProvider);
        // Sans autorisation, il n'y a rien à programmer.
        if (plan.isNotEmpty && !await service.areEnabled()) return;
        await service.replaceAll(plan);
        _lastSignature = signature;
      } catch (error) {
        debugPrint('Programmation des rappels impossible : $error');
      } finally {
        _pendingSignature = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
