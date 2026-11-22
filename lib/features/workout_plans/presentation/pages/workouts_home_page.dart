import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';

class WorkoutsHomePage extends StatelessWidget {
  const WorkoutsHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workout')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text("Bibliothèque d'exercices"),
              subtitle: const Text('Parcourir, rechercher, mettre en favori'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.exercises),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Programmes et séances : prochaines étapes.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
