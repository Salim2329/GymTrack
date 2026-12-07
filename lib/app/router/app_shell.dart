import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../features/active_workout/presentation/widgets/active_session_banner.dart';
import '../../shared/widgets/app_bottom_navigation.dart';
import '../../features/goals/presentation/widgets/goal_watcher.dart';
import '../../features/notifications/presentation/widgets/reminder_sync_watcher.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: navigationShell),
          const ActiveSessionBanner(),
          const GoalWatcher(),
          const ReminderSyncWatcher(),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: navigationShell.currentIndex,
        onSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
