import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/spacing.dart';

Future<void> showLogProgressSheet(BuildContext context, Goal goal) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _LogProgressSheet(goal: goal),
  );
}

class _LogProgressSheet extends ConsumerStatefulWidget {
  final Goal goal;

  const _LogProgressSheet({required this.goal});

  @override
  ConsumerState<_LogProgressSheet> createState() => _LogProgressSheetState();
}

class _LogProgressSheetState extends ConsumerState<_LogProgressSheet> {
  late final _valueCtrl =
      TextEditingController(text: _formatValue(widget.goal.currentValue));
  bool _saving = false;

  @override
  void dispose() {
    _valueCtrl.dispose();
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Text(widget.goal.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Spacing.sm),
            Text(
              'Target: ${_formatValue(widget.goal.targetValue)} ${widget.goal.targetMetric}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: Spacing.lg),
            TextField(
              controller: _valueCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(labelText: 'Current progress (${widget.goal.targetMetric})'),
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save progress'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final value = double.tryParse(_valueCtrl.text.trim());
    if (value == null) return;

    setState(() => _saving = true);
    try {
      await ref.read(goalServiceProvider).updateProgress(widget.goal.id, value);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

String _formatValue(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
