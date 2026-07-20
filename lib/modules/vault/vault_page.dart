import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/typography.dart';

final _vaultStreamProvider = StreamProvider<VaultAccount?>((ref) {
  return ref.watch(vaultRepositoryProvider).watchDefault();
});

String _formatMinorUnits(int minorUnits) => 'NPR ${(minorUnits / 100).toStringAsFixed(2)}';

class VaultPage extends ConsumerWidget {
  const VaultPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vault = ref.watch(_vaultStreamProvider);
    final scheme = Theme.of(context).colorScheme;

    return vault.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Failed to load vault: $err')),
      data: (account) {
        final available = account?.balanceMinorUnits ?? 0;
        final locked = account?.lockedBalanceMinorUnits ?? 0;

        return ListView(
          padding: const EdgeInsets.all(Spacing.lg),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance, size: 18, color: scheme.primary),
                        const SizedBox(width: Spacing.sm),
                        Text(
                          'DISCIPLINE VAULT',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                letterSpacing: 1.2,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacing.lg),
                    Text(
                      _formatMinorUnits(available),
                      style: LifeOSTypography.ledger(
                        context,
                        fontSize: 36,
                        fontWeight: FontWeight.w600,
                      ).copyWith(color: scheme.primary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Available',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    if (locked > 0) ...[
                      const SizedBox(height: Spacing.lg),
                      Divider(color: scheme.outline, height: 1),
                      const SizedBox(height: Spacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.lock_outline, size: 16, color: LifeOSColors.warning),
                              const SizedBox(width: Spacing.sm),
                              Text(
                                'Locked (pending recovery)',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          Text(
                            _formatMinorUnits(locked),
                            style: LifeOSTypography.ledger(context, fontWeight: FontWeight.w600)
                                .copyWith(color: LifeOSColors.warning),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: Spacing.lg),
            Text(
              'Locked funds move here automatically when a Contract '
              'breaches, and release when its recovery actions are '
              'completed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}
