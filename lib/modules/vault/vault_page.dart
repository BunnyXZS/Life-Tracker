import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';

final _vaultStreamProvider = StreamProvider<VaultAccount?>((ref) {
  return ref.watch(vaultRepositoryProvider).watchDefault();
});

String _formatMinorUnits(int minorUnits) => 'NPR ${(minorUnits / 100).toStringAsFixed(2)}';

class VaultPage extends ConsumerWidget {
  const VaultPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vault = ref.watch(_vaultStreamProvider);

    return vault.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load vault: $err')),
      data: (account) {
        final available = account?.balanceMinorUnits ?? 0;
        final locked = account?.lockedBalanceMinorUnits ?? 0;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Discipline Vault', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 16),
                      _StatRow(label: 'Available', value: _formatMinorUnits(available)),
                      const SizedBox(height: 8),
                      _StatRow(
                        label: 'Locked (pending recovery)',
                        value: _formatMinorUnits(locked),
                        emphasize: locked > 0,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Locked funds move here automatically when a Contract '
                'breaches, and release when its recovery actions are '
                'completed. See docs/ARCHITECTURE.md §9.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _StatRow({required this.label, required this.value, this.emphasize = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: emphasize ? Colors.redAccent : null,
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }
}
