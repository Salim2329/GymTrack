import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/app.dart';
import 'package:gymtrack/features/auth/domain/entities/app_user.dart';
import 'package:gymtrack/features/auth/presentation/providers/auth_providers.dart';

void main() {
  testWidgets('utilisateur connecté : affiche le Dashboard', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AppUser(uid: 'test-uid')),
          ),
        ],
        child: const GymTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GymTrack – Firebase connecté'), findsOneWidget);
  });

  testWidgets('utilisateur déconnecté : affiche la page de connexion', (
    tester,
  ) async {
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
