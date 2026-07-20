import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/typography.dart';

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
    final scheme = Theme.of(context).colorScheme;

    return entries.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load timeline: $err')),
      data: (rows) {
        if (rows.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 40, color: scheme.onSurfaceVariant),
                  const SizedBox(height: Spacing.lg),
                  Text(
                    'Nothing recorded yet',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Spacing.sm),
                  Text(
                    'Create a Contract and log a habit check-in to see it '
                    'appear here.',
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
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: Spacing.xxl),
          itemCount: rows.length,
          separatorBuilder: (_, _) => Divider(height: 1, indent: 56, color: scheme.outline),
          itemBuilder: (context, i) {
            final e = rows[i];
            final isSevere = e.severity == 'high';
            final markColor = isSevere ? LifeOSColors.danger : LifeOSColors.success;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(
                      isSevere ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                      color: markColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: Spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title, style: Theme.of(context).textTheme.bodyLarge),
                        const SizedBox(height: 2),
                        Text(
                          e.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Text(
                    intl.DateFormat.MMMd().add_Hm().format(e.timestamp),
                    style: LifeOSTypography.ledger(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ).copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
