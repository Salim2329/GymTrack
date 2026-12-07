import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_providers.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: profileAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          message: Failure.from(error).message,
          onRetry: () => ref.invalidate(userProfileProvider),
        ),
        data: (profile) {
          final name = (profile?.displayName ?? user?.displayName ?? '').trim();
          final email = profile?.email ?? user?.email ?? '';
          final inPounds = profile?.weightUnit == WeightUnit.lb;
          final weightKg = profile?.currentWeightKg;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.surface,
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: AppTextStyles.headline.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Text(
                  name.isEmpty ? 'Athlète' : name,
                  style: AppTextStyles.headline,
                ),
              ),
              Center(child: Text(email, style: AppTextStyles.caption)),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _InfoRow(
                        'Niveau',
                        profile?.fitnessLevel?.label ?? 'Non renseigné',
                      ),
                      _InfoRow(
                        'Objectif',
                        profile?.primaryGoal?.label ?? 'Non renseigné',
                      ),
                      _InfoRow(
                        'Taille',
                        profile?.heightCm == null
                            ? 'Non renseignée'
                            : '${profile!.heightCm} cm',
                      ),
                      _InfoRow(
                        'Poids actuel',
                        weightKg == null
                            ? 'Non renseigné'
                            : Formatters.weight(weightKg, inPounds: inPounds),
                      ),
                      _InfoRow(
                        'Date de naissance',
                        profile?.birthDate == null
                            ? 'Non renseignée'
                            : Formatters.date(profile!.birthDate!),
                      ),
                      _InfoRow(
                        'Unité de poids',
                        (profile?.weightUnit ?? WeightUnit.kg).value,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications et rappels'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.notificationSettings),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Modifier le profil',
                icon: Icons.edit_outlined,
                onPressed: () => context.push(AppRoutes.profileEdit),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Se déconnecter',
                onPressed: () async {
                  final confirmed = await ConfirmDialog.show(
                    context,
                    title: 'Se déconnecter ?',
                    message: 'Tu pourras te reconnecter à tout moment.',
                    confirmLabel: 'Se déconnecter',
                  );
                  if (confirmed) {
                    // Les rappels appartiennent au compte : on les annule.
                    try {
                      await ref.read(notificationServiceProvider).cancelAll();
                    } catch (_) {}
                    await ref.read(authControllerProvider.notifier).signOut();
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.isLast = false});

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(value, style: AppTextStyles.body),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}
