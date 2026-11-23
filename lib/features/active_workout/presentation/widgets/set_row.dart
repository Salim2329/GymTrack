import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/active_session.dart';

class SetRow extends StatefulWidget {
  const SetRow({
    super.key,
    required this.number,
    required this.set,
    required this.onChanged,
    required this.onToggle,
  });

  final int number;
  final SetEntry set;
  final void Function({double? weightKg, int? reps}) onChanged;
  final VoidCallback onToggle;

  @override
  State<SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<SetRow> {
  late final TextEditingController _weight = TextEditingController(
    text: _formatWeight(widget.set.weightKg),
  );
  late final TextEditingController _reps = TextEditingController(
    text: widget.set.reps == 0 ? '' : '${widget.set.reps}',
  );

  static String _formatWeight(double kg) {
    if (kg == 0) return '';
    final text = kg == kg.roundToDouble() ? '${kg.toInt()}' : '$kg';
    return text.replaceAll('.', ',');
  }

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.set.isCompleted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text('${widget.number}', style: AppTextStyles.body),
          ),
          Expanded(
            child: Semantics(
              textField: true,
              label: 'Poids de la série ${widget.number}, en kilogrammes',
              child: TextField(
                controller: _weight,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                decoration: const InputDecoration(isDense: true, hintText: '0'),
                onChanged: (value) {
                  final parsed = Validators.parseNumber(value);
                  widget.onChanged(
                    weightKg: (parsed == null || parsed < 0) ? 0 : parsed,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Semantics(
              textField: true,
              label: 'Répétitions de la série ${widget.number}',
              child: TextField(
                controller: _reps,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                decoration: const InputDecoration(isDense: true, hintText: '0'),
                onChanged: (value) =>
                    widget.onChanged(reps: int.tryParse(value.trim()) ?? 0),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          done
              ? IconButton.filled(
                  tooltip: 'Série ${widget.number} validée : annuler',
                  onPressed: widget.onToggle,
                  icon: const Icon(Icons.check),
                )
              : IconButton.outlined(
                  tooltip: 'Valider la série ${widget.number}',
                  onPressed: widget.onToggle,
                  icon: const Icon(Icons.check),
                ),
        ],
      ),
    );
  }
}
