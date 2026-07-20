import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../core/database/app_database.dart';
import '../../core/providers.dart';

final _timelineStreamProvider = StreamProvider<List<TimelineEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(db.timelineEntries)
        ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
      .watch();
});

class TimelinePage extends ConsumerWidget {
  const TimelinePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(_timelineStreamProvider);

    return entries.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load timeline: $err')),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Nothing recorded yet. Create a Contract and log a habit '
                'check-in to see it appear here.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final e = rows[i];
            final isSevere = e.severity == 'high';
            return ListTile(
              leading: Icon(
                isSevere ? Icons.warning_amber_rounded : Icons.circle_outlined,
                color: isSevere ? Colors.redAccent : null,
              ),
              title: Text(e.title),
              subtitle: Text(e.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Text(
                intl.DateFormat.MMMd().add_Hm().format(e.timestamp),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            );
          },
        );
      },
    );
  }
}
