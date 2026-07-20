import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/spacing.dart';

const _moods = ['😊', '🙂', '😐', '😔', '😣'];

Future<void> showComposeJournalSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ComposeJournalSheet(),
  );
}

class _ComposeJournalSheet extends ConsumerStatefulWidget {
  const _ComposeJournalSheet();

  @override
  ConsumerState<_ComposeJournalSheet> createState() => _ComposeJournalSheetState();
}

class _ComposeJournalSheetState extends ConsumerState<_ComposeJournalSheet> {
  final _bodyCtrl = TextEditingController();
  String? _mood;
  bool _saving = false;

  @override
  void dispose() {
    _bodyCtrl.dispose();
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
            Text('New Entry', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Spacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final m in _moods)
                  _MoodOption(
                    emoji: m,
                    selected: _mood == m,
                    onTap: () => setState(() => _mood = _mood == m ? null : m),
                  ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            TextField(
              controller: _bodyCtrl,
              autofocus: true,
              maxLines: 6,
              minLines: 4,
              decoration: const InputDecoration(
                labelText: 'What happened, what are you thinking?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: Spacing.xl),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final body = _bodyCtrl.text.trim();
    if (body.isEmpty) return;

    setState(() => _saving = true);
    try {
      await ref.read(journalServiceProvider).createEntry(body: body, mood: _mood);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _MoodOption extends StatelessWidget {
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  const _MoodOption({required this.emoji, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? scheme.primary.withValues(alpha: 0.18) : Colors.transparent,
          border: Border.all(color: selected ? scheme.primary : scheme.outline),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}
