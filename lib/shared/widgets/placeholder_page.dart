import 'package:flutter/material.dart';

import 'empty_state_view.dart';

/// Page provisoire pour les onglets pas encore développés.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyStateView(
        icon: icon,
        title: 'Bientôt disponible',
        message: 'Cette section sera ajoutée dans une prochaine étape.',
      ),
    );
  }
}
