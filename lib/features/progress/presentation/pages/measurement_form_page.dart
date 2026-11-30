import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/confirm_dialog.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../domain/entities/body_measurement.dart';
import '../providers/progress_providers.dart';

class MeasurementFormPage extends ConsumerStatefulWidget {
  const MeasurementFormPage({super.key, this.measurementId});

  /// Null : nouvelle mesure. Sinon : modification.
  final String? measurementId;

  @override
  ConsumerState<MeasurementFormPage> createState() =>
      _MeasurementFormPageState();
}

class _MeasurementFormPageState extends ConsumerState<MeasurementFormPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<BodyMetric, TextEditingController> _controllers = {
    for (final metric in BodyMetric.values) metric: TextEditingController(),
  };

  BodyMeasurement? _existing;
  late DateTime _date;

  bool get _isEdit => widget.measurementId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.measurementId;
    if (id != null) {
      _existing = ref
          .read(measurementsProvider)
          .value
          ?.where((m) => m.id == id)
          .firstOrNull;
    }
    _date = _existing?.recordedAt ?? DateTime.now();
    for (final metric in BodyMetric.values) {
      final value = _existing?.value(metric);
      if (value != null) {
        _controllers[metric]!.text = Formatters.decimal(value);
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      // On garde l'heure d'origine si le jour ne change pas ; sinon midi,
      // ou l'heure actuelle pour aujourd'hui.
      final sameDay =
          picked.year == _date.year &&
          picked.month == _date.month &&
          picked.day == _date.day;
      if (sameDay) return;
      final isToday =
          picked.year == now.year &&
          picked.month == now.month &&
          picked.day == now.day;
      _date = isToday
          ? now
          : DateTime(picked.year, picked.month, picked.day, 12);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);

    final values = <BodyMetric, double>{};
    for (final metric in BodyMetric.values) {
      final value = Validators.parseNumber(_controllers[metric]!.text);
      if (value != null) values[metric] = value;
    }
    if (values.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Renseigne au moins une valeur.')),
      );
      return;
    }

    final draft = MeasurementDraft(recordedAt: _date, values: values);
    final controller = ref.read(measurementControllerProvider.notifier);
    final ok = _isEdit
        ? await controller.edit(widget.measurementId!, draft)
        : await controller.add(draft);

    if (!mounted) return;
    if (ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isEdit ? 'Mesure modifiée.' : 'Mesure enregistrée.'),
        ),
      );
      context.pop();
    } else {
      final error = ref.read(measurementControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Supprimer cette mesure ?',
      message:
          'La mesure du ${Formatters.date(_date)} sera supprimée. '
          'Cette action est définitive.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final ok = await ref
        .read(measurementControllerProvider.notifier)
        .delete(widget.measurementId!);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Mesure supprimée.')),
      );
      context.pop();
    } else {
      final error = ref.read(measurementControllerProvider).error;
      messenger.showSnackBar(
        SnackBar(content: Text(Failure.from(error!).message)),
      );
    }
  }

  IconData _iconFor(BodyMetric metric) => metric == BodyMetric.weight
      ? Icons.monitor_weight_outlined
      : Icons.straighten;

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(measurementControllerProvider).isLoading;
    final title = _isEdit ? 'Modifier la mesure' : 'Nouvelle mesure';

    if (_isEdit && _existing == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ref.watch(measurementsProvider).isLoading
            ? const LoadingView()
            : const ErrorView(message: 'Mesure introuvable.'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Supprimer la mesure',
              icon: const Icon(Icons.delete_outline),
              onPressed: isSaving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SecondaryButton(
                  label: 'Date : ${Formatters.date(_date)}',
                  onPressed: _pickDate,
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'Renseigne au moins une valeur. Les champs vides restent '
                  'non mesurés (ils ne comptent pas comme zéro).',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final metric in BodyMetric.values) ...[
                  AppTextField(
                    label: '${metric.label} (${metric.unit})',
                    controller: _controllers[metric],
                    validator: Validators.optionalInRange(
                      field: 'La valeur',
                      min: metric.min,
                      max: metric.max,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    prefixIcon: _iconFor(metric),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: 'Enregistrer',
                  isLoading: isSaving,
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
