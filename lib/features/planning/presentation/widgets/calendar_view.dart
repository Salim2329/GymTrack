import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../history/domain/entities/workout_session_summary.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../history/presentation/widgets/session_card.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../domain/entities/planned_session.dart';
import '../../domain/planning_logic.dart';
import '../providers/planning_providers.dart';

/// Calendrier des séances réalisées (point plein) et planifiées (anneau).
class CalendarView extends ConsumerStatefulWidget {
  const CalendarView({super.key});

  @override
  ConsumerState<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends ConsumerState<CalendarView> {
  DateTime _focused = DateTime.now();
  DateTime _selected = PlanningLogic.dateOnly(DateTime.now());

  Widget _dot({required bool filled}) => Container(
    width: 8,
    height: 8,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? AppColors.textPrimary : Colors.transparent,
      border: Border.all(color: AppColors.textPrimary, width: 1.5),
    ),
  );

  Widget _legendItem(bool filled, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _dot(filled: filled),
      const SizedBox(width: AppSpacing.xs),
      Text(label, style: AppTextStyles.caption),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(completedSessionsProvider);
    final plannedAsync = ref.watch(plannedSessionsProvider);
    final inPounds =
        ref.watch(userProfileProvider).value?.weightUnit == WeightUnit.lb;

    final error = sessionsAsync.asError ?? plannedAsync.asError;
    if (error != null) {
      return ErrorView(
        message: Failure.from(error.error).message,
        onRetry: () {
          ref.invalidate(completedSessionsProvider);
          ref.invalidate(plannedSessionsProvider);
        },
      );
    }
    if (!sessionsAsync.hasValue || !plannedAsync.hasValue) {
      return const LoadingView();
    }

    final sessions = sessionsAsync.requireValue;
    final planned = plannedAsync.requireValue;
    final completedByDay = PlanningLogic.groupByDay<WorkoutSessionSummary>(
      sessions,
      (s) => s.startedAt,
    );
    final plannedByDay = PlanningLogic.groupByDay<PlannedSession>(
      planned,
      (p) => p.scheduledAt,
    );

    final now = DateTime.now();
    final today = PlanningLogic.dateOnly(now);
    final daySessions =
        completedByDay[_selected] ?? const <WorkoutSessionSummary>[];
    final dayPlanned = [
      ...(plannedByDay[_selected] ?? const <PlannedSession>[]),
    ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final canPlan = !_selected.isBefore(today);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        TableCalendar<Object>(
          firstDay: DateTime(2020, 1, 1),
          lastDay: DateTime(now.year + 2, 12, 31),
          focusedDay: _focused,
          startingDayOfWeek: StartingDayOfWeek.monday,
          calendarFormat: CalendarFormat.month,
          availableGestures: AvailableGestures.horizontalSwipe,
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
          ),
          selectedDayPredicate: (day) => PlanningLogic.sameDay(day, _selected),
          onDaySelected: (selected, focused) => setState(() {
            _selected = PlanningLogic.dateOnly(selected);
            _focused = focused;
          }),
          onPageChanged: (focused) => _focused = focused,
          eventLoader: (day) {
            final key = PlanningLogic.dateOnly(day);
            return <Object>[
              ...(completedByDay[key] ?? const <WorkoutSessionSummary>[]),
              ...(plannedByDay[key] ?? const <PlannedSession>[]),
            ];
          },
          calendarStyle: CalendarStyle(
            defaultTextStyle: AppTextStyles.body,
            weekendTextStyle: AppTextStyles.body,
            outsideTextStyle: AppTextStyles.caption,
            todayTextStyle: AppTextStyles.body,
            selectedTextStyle: AppTextStyles.body.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
            todayDecoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            selectedDecoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          calendarBuilders: CalendarBuilders<Object>(
            headerTitleBuilder: (context, day) => Center(
              child: Text(
                Formatters.monthYear(day),
                style: AppTextStyles.title,
              ),
            ),
            dowBuilder: (context, day) => Center(
              child: Text(
                Formatters.weekdayShort(day.weekday),
                style: AppTextStyles.caption,
              ),
            ),
            markerBuilder: (context, day, events) {
              final hasDone = events.any((e) => e is WorkoutSessionSummary);
              final hasPlanned = events.any((e) => e is PlannedSession);
              if (!hasDone && !hasPlanned) return null;
              return Positioned(
                bottom: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasDone) _dot(filled: true),
                    if (hasPlanned) _dot(filled: false),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.lg,
          children: [
            _legendItem(true, 'Séance réalisée'),
            _legendItem(false, 'Séance planifiée'),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          '${Formatters.dateWithWeekday(_selected)} ${_selected.year}',
          style: AppTextStyles.title,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (daySessions.isEmpty && dayPlanned.isEmpty)
          const Text(
            'Aucune séance réalisée ni planifiée ce jour.',
            style: AppTextStyles.caption,
          ),
        for (final session in daySessions)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SessionCard(
              session: session,
              inPounds: inPounds,
              onTap: () => context.push(AppRoutes.sessionDetail(session.id)),
            ),
          ),
        for (final p in dayPlanned)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: Text(p.planName),
                subtitle: Text(
                  '${Formatters.time(p.scheduledAt)} · '
                  '${PlanningLogic.statusOf(p, sessions, now).label}'
                  '${p.reminderEnabled ? ' · rappel activé' : ''}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.plannedEdit(p.id)),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Planifier une séance',
          onPressed: canPlan
              ? () => context.push(AppRoutes.plannedNew, extra: _selected)
              : null,
        ),
        if (!canPlan)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'On ne planifie que pour aujourd\'hui ou plus tard.',
              style: AppTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
