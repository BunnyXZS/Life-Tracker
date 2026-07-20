import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../vault/vault_page.dart';
import 'create_contract_sheet.dart';

class ContractsPage extends ConsumerWidget {
  const ContractsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contracts = ref.watch(_contractsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contracts'),
        actions: [
          IconButton(
            tooltip: 'Discipline Vault — stakes at risk',
            icon: const Icon(Icons.account_balance_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Vault')),
                  body: const VaultPage(),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Evaluate all contracts now\n(temporary, until background scheduling exists)',
            icon: const Icon(Icons.play_circle_outline),
            onPressed: () async {
              await ref.read(contractEngineProvider).evaluateAll();
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Contracts evaluated')));
              }
            },
          ),
        ],
      ),
      body: contracts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load contracts: $err')),
        data: (rows) {
          if (rows.isEmpty) {
            return _EmptyState(context: context);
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
              child: _ContractTile(contract: rows[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'contractsFab',
        onPressed: () => showCreateContractSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final BuildContext context;

  const _EmptyState({required this.context});

  @override
  Widget build(BuildContext _) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.handshake_outlined, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: Spacing.lg),
            Text(
              'No contracts yet',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              'Tap + to create one — e.g. "Run 5km, 3x/week" with a reward '
              'and a penalty.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

final _contractsStreamProvider = StreamProvider<List<Contract>>((ref) {
  return ref.watch(contractRepositoryProvider).watchAll();
});

class _ContractTile extends ConsumerWidget {
  final Contract contract;

  const _ContractTile({required this.contract});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitId = (jsonDecode(
      contract.type == ContractType.abstinence ? contract.targetJson : contract.frequencyJson,
    ) as Map<String, dynamic>)['habitId'] as String?;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(contract.title, style: Theme.of(context).textTheme.titleMedium),
                ),
                const SizedBox(width: Spacing.sm),
                _StatusChip(status: contract.status),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              contract.type == ContractType.abstinence ? 'Abstinence contract' : 'Frequency contract',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (habitId != null && contract.status == ContractStatus.active) ...[
              const SizedBox(height: Spacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => ref.read(habitServiceProvider).logCompletion(habitId),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(
                    contract.type == ContractType.abstinence ? 'Log slip' : 'Log check-in',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ContractStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      ContractStatus.active => (Theme.of(context).colorScheme.primary, 'Active'),
      ContractStatus.fulfilled => (LifeOSColors.success, 'Fulfilled'),
      ContractStatus.recovering => (LifeOSColors.warning, 'Recovering'),
      ContractStatus.forfeited => (LifeOSColors.danger, 'Forfeited'),
      ContractStatus.archived => (LifeOSColors.neutral, 'Archived'),
      _ => (LifeOSColors.neutral, status.name),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
