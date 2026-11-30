import 'package:flutter/material.dart';

import '../../../../shared/widgets/empty_state_view.dart';
import '../../../progress/presentation/widgets/body_progress_view.dart';

class StatsHomePage extends StatelessWidget {
  const StatsHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Statistiques'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Corps'),
              Tab(text: 'Performances'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            BodyProgressView(),
            // Remplacé à l'étape 13 (volume, fréquence, records).
            EmptyStateView(
              icon: Icons.bar_chart,
              title: 'Bientôt disponible',
              message: 'Les statistiques de performance arrivent à la prochaine étape.',
            ),
          ],
        ),
      ),
    );
  }
}
