import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../shared/widgets/app_bottom_navigation.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/progress_card.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/stat_card.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';

/// Page provisoire : aperçu du design system (données d'exemple).
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GymTrack'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text(
              'GymTrack – Firebase connecté',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.md),
            const ProgressCard(
              title: 'Objectif de la semaine',
              valueLabel: '3 / 4 séances',
              progress: 0.75,
            ),
            const SizedBox(height: AppSpacing.md),
            const Row(
              children: [
                Expanded(
                  child: StatCard(value: '12', label: 'Séances'),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatCard(value: '9 h 40', label: 'Durée'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(label: 'Démarrer une séance', onPressed: () {}),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(title: 'Dernières séances'),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: 0,
        onSelected: (_) {},
      ),
    );
  }
}
