import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/spacing.dart';

const _uuid = Uuid();

/// One form covering Contract + linked Habit + Reward + Penalty + Recovery
/// policy — mirrors the vision doc's example: "Run 5km 3x/week, reward
/// NPR 500, penalty NPR 1000 locked, recovery: 2 extra runs."
Future<void> showCreateContractSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _CreateContractSheet(),
  );
}

class _CreateContractSheet extends ConsumerStatefulWidget {
  const _CreateContractSheet();

  @override
  ConsumerState<_CreateContractSheet> createState() => _CreateContractSheetState();
}

class _CreateContractSheetState extends ConsumerState<_CreateContractSheet> {
  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _habitTitleCtrl = TextEditingController();
  final _timesCtrl = TextEditingController(text: '3');
  final _durationDaysCtrl = TextEditingController(text: '28');
  final _rewardDescCtrl = TextEditingController();
  final _rewardAmountCtrl = TextEditingController();
  final _penaltyDescCtrl = TextEditingController();
  final _penaltyAmountCtrl = TextEditingController();
  final _recoveryDescCtrl = TextEditingController(text: 'Complete 2 extra sessions');
  final _recoveryCountCtrl = TextEditingController(text: '2');
  final _recoveryDeadlineDaysCtrl = TextEditingController(text: '7');

  ContractType _type = ContractType.habitBound;
  ContractPeriodOption _period = ContractPeriodOption.week;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _titleCtrl,
      _habitTitleCtrl,
      _timesCtrl,
      _durationDaysCtrl,
      _rewardDescCtrl,
      _rewardAmountCtrl,
      _penaltyDescCtrl,
      _penaltyAmountCtrl,
      _recoveryDescCtrl,
      _recoveryCountCtrl,
      _recoveryDeadlineDaysCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: Spacing.lg,
          right: Spacing.lg,
          top: Spacing.sm,
          bottom: MediaQuery.of(context).viewInsets.bottom + Spacing.lg,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: Spacing.lg),
                    decoration: BoxDecoration(
                      color: scheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text('New Contract', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: Spacing.lg),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'Contract title'),
                  validator: _required,
                ),
                const SizedBox(height: Spacing.md),
                SegmentedButton<ContractType>(
                segments: const [
                  ButtonSegment(value: ContractType.habitBound, label: Text('Frequency')),
                  ButtonSegment(value: ContractType.abstinence, label: Text('Abstinence')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _habitTitleCtrl,
                decoration: InputDecoration(
                  labelText: _type == ContractType.habitBound
                      ? 'Habit to track (e.g. "Run 5km")'
                      : 'Slip to track (e.g. "Ate junk food")',
                ),
                validator: _required,
              ),
              if (_type == ContractType.habitBound) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _timesCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Times'),
                        validator: _requiredInt,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<ContractPeriodOption>(
                        initialValue: _period,
                        decoration: const InputDecoration(labelText: 'Per'),
                        items: ContractPeriodOption.values
                            .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                            .toList(),
                        onChanged: (v) => setState(() => _period = v!),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<ContractPeriodOption>(
                  initialValue: _period,
                  decoration: const InputDecoration(labelText: 'Evaluation period'),
                  items: ContractPeriodOption.values
                      .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                      .toList(),
                  onChanged: (v) => setState(() => _period = v!),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationDaysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Contract duration (days)',
                  helperText: 'Reward unlocks once the full duration is fulfilled',
                ),
                validator: _requiredInt,
              ),
              const SizedBox(height: Spacing.xl),
              _SectionLabel(icon: Icons.card_giftcard, label: 'Reward'),
              const SizedBox(height: Spacing.sm),
              TextFormField(
                controller: _rewardDescCtrl,
                decoration: const InputDecoration(labelText: 'Description (optional)'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _rewardAmountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount, NPR (optional)'),
              ),
              const SizedBox(height: Spacing.xl),
              _SectionLabel(icon: Icons.lock_outline, label: 'Penalty'),
              const SizedBox(height: Spacing.sm),
              TextFormField(
                controller: _penaltyDescCtrl,
                decoration: const InputDecoration(labelText: 'Description (optional)'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _penaltyAmountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount to lock, NPR (optional)'),
              ),
              const SizedBox(height: Spacing.xl),
              _SectionLabel(icon: Icons.restart_alt, label: 'Recovery (on breach)'),
              const SizedBox(height: Spacing.sm),
              TextFormField(
                controller: _recoveryDescCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _recoveryCountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Actions required'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _recoveryDeadlineDaysCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Deadline (days)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Create Contract'),
              ),
              const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _requiredInt(String? v) =>
      (v == null || int.tryParse(v.trim()) == null) ? 'Enter a number' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final habitRepo = ref.read(habitRepositoryProvider);
      final contractRepo = ref.read(contractRepositoryProvider);
      final db = ref.read(appDatabaseProvider);

      final habitId = await habitRepo.create(
        title: _habitTitleCtrl.text.trim(),
        cadence: {'period': _period.value},
      );

      String? rewardId;
      final rewardAmount = int.tryParse(_rewardAmountCtrl.text.trim());
      if (_rewardDescCtrl.text.trim().isNotEmpty || rewardAmount != null) {
        rewardId = _uuid.v4();
        await db.into(db.rewards).insert(
              RewardsCompanion.insert(
                id: rewardId,
                description: _rewardDescCtrl.text.trim().isEmpty
                    ? 'Reward'
                    : _rewardDescCtrl.text.trim(),
                valueType: RewardValueType.monetary,
                valueAmountMinorUnits: Value(rewardAmount == null ? null : rewardAmount * 100),
              ),
            );
      }

      String? penaltyId;
      final penaltyAmount = int.tryParse(_penaltyAmountCtrl.text.trim());
      if (_penaltyDescCtrl.text.trim().isNotEmpty || penaltyAmount != null) {
        penaltyId = _uuid.v4();
        await db.into(db.penalties).insert(
              PenaltiesCompanion.insert(
                id: penaltyId,
                description: _penaltyDescCtrl.text.trim().isEmpty
                    ? 'Penalty'
                    : _penaltyDescCtrl.text.trim(),
                unit: PenaltyUnit.currency,
                amountMinorUnits: Value(penaltyAmount == null ? null : penaltyAmount * 100),
              ),
            );
      }

      Map<String, dynamic>? recoveryPolicy;
      final recoveryCount = int.tryParse(_recoveryCountCtrl.text.trim());
      if (penaltyId != null && recoveryCount != null && recoveryCount > 0) {
        recoveryPolicy = {
          'description': _recoveryDescCtrl.text.trim(),
          'requiredCount': recoveryCount,
          'deadlineDays': int.tryParse(_recoveryDeadlineDaysCtrl.text.trim()) ?? 7,
        };
      }

      final startDate = DateTime.now();
      final durationDays = int.parse(_durationDaysCtrl.text.trim());
      final endDate = startDate.add(Duration(days: durationDays));

      final frequency = {
        'habitId': habitId,
        'period': _period.value,
        if (_type == ContractType.habitBound) 'times': int.parse(_timesCtrl.text.trim()),
      };
      final target = {'habitId': habitId};

      await contractRepo.create(
        title: _titleCtrl.text.trim(),
        type: _type,
        frequency: frequency,
        target: target,
        rewardId: rewardId,
        penaltyId: penaltyId,
        recoveryPolicy: recoveryPolicy,
        startDate: startDate,
        endDate: endDate,
      );

      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SectionLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 16, color: scheme.onSurfaceVariant),
        const SizedBox(width: Spacing.sm),
        Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                letterSpacing: 1.0,
              ),
        ),
      ],
    );
  }
}

enum ContractPeriodOption {
  day('day', 'Day'),
  week('week', 'Week'),
  month('month', 'Month');

  final String value;
  final String label;

  const ContractPeriodOption(this.value, this.label);
}
