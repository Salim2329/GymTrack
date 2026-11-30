import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/app/theme/app_theme.dart';
import 'package:gymtrack/features/profile/presentation/providers/profile_providers.dart';
import 'package:gymtrack/features/progress/domain/entities/body_measurement.dart';
import 'package:gymtrack/features/progress/presentation/pages/measurement_form_page.dart';
import 'package:gymtrack/features/progress/presentation/providers/progress_providers.dart';
import 'package:gymtrack/features/progress/presentation/widgets/body_progress_view.dart';

Widget app(Widget home, List<Override> overrides) => ProviderScope(
  overrides: [
    userProfileProvider.overrideWith((ref) => Stream.value(null)),
    ...overrides,
  ],
  child: MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: home),
  ),
);

void main() {
  testWidgets('sans mesure : état vide', (tester) async {
    await tester.pumpWidget(
      app(const BodyProgressView(), [
        measurementsProvider.overrideWith(
          (ref) => Stream.value(const <BodyMeasurement>[]),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aucune mesure'), findsOneWidget);
    expect(find.text('Ajouter une mesure'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('avec mesures : graphique, comparaison et historique', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await tester.pumpWidget(
      app(const BodyProgressView(), [
        measurementsProvider.overrideWith(
          (ref) => Stream.value([
            BodyMeasurement(
              id: 'b',
              recordedAt: now.subtract(const Duration(days: 2)),
              values: const {BodyMetric.weight: 74.5, BodyMetric.waist: 82},
            ),
            BodyMeasurement(
              id: 'a',
              recordedAt: now.subtract(const Duration(days: 20)),
              values: const {BodyMetric.weight: 76},
            ),
          ]),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('Poids (kg)'), findsOneWidget);
    expect(find.text('Comparer deux mesures'), findsOneWidget);
    expect(find.text('Historique des mesures'), findsOneWidget);
    expect(
      find.textContaining('Variation sur la période : −1,5 kg'),
      findsWidgets,
    );
  });

  testWidgets('formulaire : au moins une valeur est exigée', (tester) async {
    await tester.pumpWidget(app(const MeasurementFormPage(), const []));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Renseigne au moins une valeur.'), findsOneWidget);
  });

  testWidgets('formulaire : une valeur hors plage est refusée', (tester) async {
    await tester.pumpWidget(app(const MeasurementFormPage(), const []));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Poids (kg)'),
      '5',
    );
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(
      find.text('La valeur doit être comprise entre 20 et 500.'),
      findsOneWidget,
    );
  });
}
