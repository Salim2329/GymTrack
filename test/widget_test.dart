import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/main.dart';

void main() {
  testWidgets('GymTrackApp affiche le message de démarrage', (tester) async {
    await tester.pumpWidget(const GymTrackApp());

    expect(find.text('GymTrack – Firebase connecté'), findsOneWidget);
  });
}
