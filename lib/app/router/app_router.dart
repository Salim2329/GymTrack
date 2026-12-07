import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import 'app_shell.dart';

import '../../features/exercises/presentation/pages/exercise_detail_page.dart';
import '../../features/exercises/presentation/pages/exercise_form_page.dart';
import '../../features/exercises/presentation/pages/exercise_library_page.dart';
import '../../features/workout_plans/presentation/pages/workouts_home_page.dart';

import '../../features/workout_plans/presentation/pages/exercise_picker_page.dart';
import '../../features/workout_plans/presentation/pages/plan_detail_page.dart';
import '../../features/workout_plans/presentation/pages/plan_editor_page.dart';

import '../../features/active_workout/domain/entities/session_summary.dart';
import '../../features/active_workout/presentation/pages/active_workout_page.dart';
import '../../features/active_workout/presentation/pages/workout_summary_page.dart';

import '../../features/history/presentation/pages/history_page.dart';
import '../../features/history/presentation/pages/session_detail_page.dart';
import '../../features/progress/presentation/pages/measurement_form_page.dart';
import '../../features/progress/presentation/pages/stats_home_page.dart';

import '../../features/goals/presentation/pages/goal_form_page.dart';
import '../../features/goals/presentation/pages/goals_page.dart';
import '../../features/notifications/presentation/pages/notification_settings_page.dart';
import '../../features/planning/presentation/pages/planned_session_form_page.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const dashboard = '/dashboard';
  static const workouts = '/workouts';
  static const statistics = '/statistics';
  static const history = '/history';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';

  static const publicRoutes = {login, register, forgotPassword};

  static const exercises = '/workouts/exercises';
  static const exerciseNew = '/workouts/exercises/new';
  static String exerciseDetail(String id) => '$exercises/$id';
  static String exerciseEdit(String id) => '$exercises/$id/edit';

  static const planNew = '/workouts/plans/new';
  static String planDetail(String id) => '/workouts/plans/$id';
  static String planEdit(String id) => '/workouts/plans/$id/edit';
  static const exercisePicker = '/workouts/exercise-picker';

  static const activeWorkout = '/workouts/active';
  static const workoutSummary = '/workouts/summary';

  static String sessionDetail(String id) => '/history/$id';

  static const measurementNew = '/statistics/measurements/new';
  static String measurementEdit(String id) =>
      '/statistics/measurements/$id/edit';
  static const goals = '/dashboard/goals';
  static const goalNew = '/dashboard/goals/new';
  static String goalEdit(String id) => '/dashboard/goals/$id';

  static const plannedNew = '/history/planned/new';
  static String plannedEdit(String id) => '/history/planned/$id';
  static const notificationSettings = '/profile/notifications';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      // Firebase Auth n'a pas encore répondu : on attend sur le Splash.
      if (auth.isLoading && !auth.hasValue && !auth.hasError) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final isLoggedIn = auth.value != null;
      final isPublic = AppRoutes.publicRoutes.contains(location);

      if (!isLoggedIn) return isPublic ? null : AppRoutes.login;
      if (isPublic || location == AppRoutes.splash) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (context, state) => const DashboardPage(),
                routes: [
                  GoRoute(
                    path: 'goals',
                    builder: (context, state) => const GoalsPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const GoalFormPage(),
                      ),
                      GoRoute(
                        path: ':id',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            GoalFormPage(goalId: state.pathParameters['id']),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.workouts,
                builder: (context, state) => const WorkoutsHomePage(),
                routes: [
                  GoRoute(
                    path: 'exercises',
                    builder: (context, state) => const ExerciseLibraryPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) => const ExerciseFormPage(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => ExerciseDetailPage(
                          exerciseId: state.pathParameters['id']!,
                        ),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            parentNavigatorKey: _rootNavigatorKey,
                            builder: (context, state) => ExerciseFormPage(
                              exerciseId: state.pathParameters['id'],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'plans/new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const PlanEditorPage(),
                  ),
                  GoRoute(
                    path: 'plans/:id',
                    builder: (context, state) =>
                        PlanDetailPage(planId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootNavigatorKey,
                        builder: (context, state) =>
                            PlanEditorPage(planId: state.pathParameters['id']),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'active',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const ActiveWorkoutPage(),
                  ),
                  GoRoute(
                    path: 'summary',
                    parentNavigatorKey: _rootNavigatorKey,
                    // Sans résumé (par exemple après un redémarrage), retour au Dashboard.
                    redirect: (context, state) => state.extra is SessionSummary
                        ? null
                        : AppRoutes.dashboard,
                    builder: (context, state) => WorkoutSummaryPage(
                      summary: state.extra! as SessionSummary,
                    ),
                  ),
                  GoRoute(
                    path: 'exercise-picker',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) =>
                        ExercisePickerPage(single: state.extra == true),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.statistics,
                builder: (context, state) => const StatsHomePage(),
                routes: [
                  GoRoute(
                    path: 'measurements/new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const MeasurementFormPage(),
                  ),
                  GoRoute(
                    path: 'measurements/:id/edit',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => MeasurementFormPage(
                      measurementId: state.pathParameters['id'],
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryPage(),
                routes: [
                  GoRoute(
                    path: 'planned/new',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => PlannedSessionFormPage(
                      initialDate: state.extra is DateTime
                          ? state.extra as DateTime
                          : null,
                    ),
                  ),
                  GoRoute(
                    path: 'planned/:plannedId',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => PlannedSessionFormPage(
                      plannedId: state.pathParameters['plannedId'],
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => SessionDetailPage(
                      sessionId: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfilePage(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (context, state) =>
                        const NotificationSettingsPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
