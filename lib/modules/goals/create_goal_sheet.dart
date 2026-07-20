import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/spacing.dart';

Future<void> showCreateGoalSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _CreateGoalSheet(),
  );
}

class _CreateGoalSheet extends ConsumerStatefulWidget {
  const _CreateGoalSheet();

  @override
  ConsumerState<_CreateGoalSheet> createState() => _CreateGoalSheetState();
}

class _CreateGoalSheetState extends ConsumerState<_CreateGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _targetMetricCtrl = TextEditingController();
  final _targetValueCtrl = TextEditingController();

  GoalHorizon _horizon = GoalHorizon.mid;
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetMetricCtrl.dispose();
    _targetValueCtrl.dispose();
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
                Text('New Goal', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: Spacing.lg),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Goal title',
                    hintText: 'e.g. Read 12 books this year',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: Spacing.md),
                SegmentedButton<GoalHorizon>(
                  segments: const [
                    ButtonSegment(value: GoalHorizon.short, label: Text('Short')),
                    ButtonSegment(value: GoalHorizon.mid, label: Text('Mid')),
                    ButtonSegment(value: GoalHorizon.long, label: Text('Long')),
                  ],
                  selected: {_horizon},
                  onSelectionChanged: (s) => setState(() => _horizon = s.first),
                ),
                const SizedBox(height: Spacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _targetValueCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Target'),
                        validator: _requiredNumber,
                      ),
                    ),
                    const SizedBox(width: Spacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _targetMetricCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          hintText: 'books, kg, NPR...',
                        ),
                        validator: _required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.xl),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Create Goal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _requiredNumber(String? v) =>
      (v == null || double.tryParse(v.trim()) == null) ? 'Enter a number' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      await ref.read(goalServiceProvider).create(
            title: _titleCtrl.text.trim(),
            horizon: _horizon,
            targetMetric: _targetMetricCtrl.text.trim(),
            targetValue: double.parse(_targetValueCtrl.text.trim()),
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
