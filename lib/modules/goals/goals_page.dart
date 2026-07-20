import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import 'create_goal_sheet.dart';
import 'log_progress_sheet.dart';

final _goalsStreamProvider = StreamProvider<List<Goal>>((ref) {
  return ref.watch(goalRepositoryProvider).watchAll();
});

class GoalsPage extends ConsumerWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(_goalsStreamProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Goals')),
      body: goals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load goals: $err')),
        data: (rows) {
          if (rows.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag_outlined, size: 40, color: scheme.onSurfaceVariant),
                    const SizedBox(height: Spacing.lg),
                    Text('No goals yet', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      'Tap + to set a long-horizon target — e.g. "Read 12 '
                      'books this year".',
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
              child: _GoalTile(goal: rows[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'goalsFab',
        onPressed: () => showCreateGoalSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _GoalTile extends StatelessWidget {
  final Goal goal;

  const _GoalTile({required this.goal});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = goal.targetValue == 0
        ? 0.0
        : (goal.currentValue / goal.targetValue).clamp(0.0, 1.0);
    final isAchieved = goal.status == GoalStatus.achieved;
    final progressColor = isAchieved ? LifeOSColors.success : scheme.primary;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isAchieved ? null : () => showLogProgressSheet(context, goal),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(goal.title, style: Theme.of(context).textTheme.titleMedium),
                  ),
                  if (isAchieved)
                    Icon(Icons.check_circle, size: 18, color: LifeOSColors.success)
                  else
                    _HorizonChip(horizon: goal.horizon),
                ],
              ),
              const SizedBox(height: Spacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: progressColor,
                ),
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                '${_formatValue(goal.currentValue)} / '
                '${_formatValue(goal.targetValue)} ${goal.targetMetric}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatValue(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

class _HorizonChip extends StatelessWidget {
  final GoalHorizon horizon;

  const _HorizonChip({required this.horizon});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (horizon) {
      GoalHorizon.short => 'Short',
      GoalHorizon.mid => 'Mid',
      GoalHorizon.long => 'Long',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
