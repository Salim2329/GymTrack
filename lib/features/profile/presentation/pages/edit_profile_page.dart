import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_providers.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;

  UserProfile? _existing;
  FitnessLevel? _level;
  PrimaryGoal? _goal;
  late WeightUnit _unit;
  DateTime? _birthDate;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(userProfileProvider).value;
    final user = ref.read(currentUserProvider);
    _existing = profile;
    _nameController = TextEditingController(
      text: profile?.displayName ?? user?.displayName ?? '',
    );
    _heightController = TextEditingController(
      text: profile?.heightCm?.toString() ?? '',
    );
    _weightController = TextEditingController(
      text: profile?.currentWeightKg == null
          ? ''
          : Formatters.weight(profile!.currentWeightKg!).replaceAll(' kg', ''),
    );
    _level = profile?.fitnessLevel;
    _goal = profile?.primaryGoal;
    _unit = profile?.weightUnit ?? WeightUnit.kg;
    _birthDate = profile?.birthDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 100),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final height = Validators.parseNumber(_heightController.text);
    final profile = UserProfile(
      uid: user.uid,
      displayName: _nameController.text.trim(),
      email: user.email,
      photoUrl: _existing?.photoUrl,
      birthDate: _birthDate,
      heightCm: height?.round(),
      currentWeightKg: Validators.parseNumber(_weightController.text),
      fitnessLevel: _level,
      primaryGoal: _goal,
      weightUnit: _unit,
      createdAt: _existing?.createdAt,
    );

    final ok = await ref.read(profileControllerProvider.notifier).save(profile);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil enregistré.')),
      );
      context.pop();
    } else {
      final error = ref.read(profileControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(profileControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le profil'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Nom affiché',
                  controller: _nameController,
                  validator: (v) => Validators.required(v, field: 'Le nom'),
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.person_outline,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Taille en cm (facultatif)',
                  controller: _heightController,
                  validator: Validators.optionalInRange(
                    field: 'La taille',
                    min: 50,
                    max: 280,
                    integer: true,
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  prefixIcon: Icons.height,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Poids actuel en kg (facultatif)',
                  controller: _weightController,
                  validator: Validators.optionalInRange(
                    field: 'Le poids',
                    min: 20,
                    max: 500,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  prefixIcon: Icons.monitor_weight_outlined,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<FitnessLevel?>(
                  initialValue: _level,
                  decoration: const InputDecoration(labelText: 'Niveau'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Non précisé'),
                    ),
                    for (final level in FitnessLevel.values)
                      DropdownMenuItem(value: level, child: Text(level.label)),
                  ],
                  onChanged: (v) => _level = v,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<PrimaryGoal?>(
                  initialValue: _goal,
                  decoration: const InputDecoration(
                    labelText: 'Objectif principal',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Non précisé'),
                    ),
                    for (final goal in PrimaryGoal.values)
                      DropdownMenuItem(value: goal, child: Text(goal.label)),
                  ],
                  onChanged: (v) => _goal = v,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<WeightUnit>(
                  initialValue: _unit,
                  decoration: const InputDecoration(
                    labelText: 'Unité de poids',
                  ),
                  items: [
                    for (final unit in WeightUnit.values)
                      DropdownMenuItem(value: unit, child: Text(unit.value)),
                  ],
                  onChanged: (v) => _unit = v ?? WeightUnit.kg,
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryButton(
                  label: _birthDate == null
                      ? 'Date de naissance (facultative)'
                      : 'Né(e) le ${Formatters.date(_birthDate!)}',
                  onPressed: _pickBirthDate,
                ),
                if (_birthDate != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() => _birthDate = null),
                      child: const Text('Effacer la date'),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  "Seul le nom est obligatoire. Les autres informations t'aident à personnaliser ton suivi.",
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Enregistrer',
                  isLoading: isLoading,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
