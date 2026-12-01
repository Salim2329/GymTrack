import 'package:flutter/material.dart';

import '../../../progress/presentation/widgets/body_progress_view.dart';
import '../../../statistics/presentation/widgets/performance_stats_view.dart';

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
              Tab(text: 'Performances'),
              Tab(text: 'Corps'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [PerformanceStatsView(), BodyProgressView()],
        ),
      ),
    );
  }
}
