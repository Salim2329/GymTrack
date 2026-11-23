import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/app.dart';
import 'package:gymtrack/features/auth/domain/entities/app_user.dart';
import 'package:gymtrack/features/auth/presentation/providers/auth_providers.dart';
import 'package:gymtrack/features/history/domain/entities/workout_session_summary.dart';
import 'package:gymtrack/features/history/presentation/providers/history_providers.dart';
import 'package:gymtrack/features/profile/domain/entities/user_profile.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';
import 'package:gymtrack/features/active_workout/presentation/providers/active_workout_providers.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('connecté sans séance : Dashboard avec état vide', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AppUser(uid: 'test-uid')),
          ),
          userProfileProvider.overrideWith(
            (ref) => Stream.value(
              const UserProfile(uid: 'test-uid', displayName: 'Salim'),
            ),
          ),
          completedSessionsProvider.overrideWith(
            (ref) => Stream.value(const <WorkoutSessionSummary>[]),
          ),
          activeSessionStoreProvider.overrideWithValue(
            InMemoryActiveSessionStore(),
          ),
        ],
        child: const GymTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Salim'), findsOneWidget);
    expect(find.text("Aucune séance pour l'instant"), findsOneWidget);
    expect(find.text('Démarrer une séance'), findsOneWidget);
  });

  testWidgets('déconnecté : affiche la page de connexion', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const GymTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
