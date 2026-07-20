import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/spacing.dart';
import 'compose_journal_sheet.dart';

final _journalStreamProvider = StreamProvider<List<JournalEntry>>((ref) {
  return ref.watch(journalRepositoryProvider).watchAll();
});

class JournalPage extends ConsumerWidget {
  const JournalPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(_journalStreamProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Journal')),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load journal: $err')),
        data: (rows) {
          if (rows.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_note, size: 40, color: scheme.onSurfaceVariant),
                    const SizedBox(height: Spacing.lg),
                    Text('No entries yet', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      'Tap + to write a reflection.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              Spacing.lg,
              Spacing.lg,
              Spacing.lg,
              Spacing.xxl + 56,
            ),
            itemCount: rows.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: Spacing.md),
              child: _JournalTile(entry: rows[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'journalFab',
        onPressed: () => showComposeJournalSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _JournalTile extends StatelessWidget {
  final JournalEntry entry;

  const _JournalTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (entry.mood != null) ...[
                  Text(entry.mood!, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: Spacing.sm),
                ],
                Expanded(
                  child: Text(
                    intl.DateFormat.yMMMd().add_Hm().format(entry.timestamp),
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            Text(entry.body, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
