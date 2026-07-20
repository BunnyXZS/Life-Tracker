import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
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
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No contracts yet. Tap + to create one — e.g. '
                  '"Run 5km, 3x/week" with a reward and a penalty.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) => _ContractTile(contract: rows[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCreateContractSheet(context, ref),
        child: const Icon(Icons.add),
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

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(contract.title, style: Theme.of(context).textTheme.titleMedium),
                ),
                _StatusChip(status: contract.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              contract.type == ContractType.abstinence ? 'Abstinence contract' : 'Frequency contract',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (habitId != null && contract.status == ContractStatus.active) ...[
              const SizedBox(height: 8),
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
      ContractStatus.active => (Colors.blue, 'Active'),
      ContractStatus.fulfilled => (Colors.green, 'Fulfilled'),
      ContractStatus.recovering => (Colors.orange, 'Recovering'),
      ContractStatus.forfeited => (Colors.red, 'Forfeited'),
      ContractStatus.archived => (Colors.grey, 'Archived'),
      _ => (Colors.grey, status.name),
    };
    return Chip(
      label: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      backgroundColor: color,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}
