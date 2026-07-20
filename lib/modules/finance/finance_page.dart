import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../core/database/app_database.dart';
import '../../core/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/typography.dart';
import 'add_transaction_sheet.dart';

final _balanceStreamProvider = StreamProvider<int>((ref) {
  return ref.watch(financeRepositoryProvider).watchBalanceMinorUnits();
});

final _transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(financeRepositoryProvider).watchTransactions();
});

String _formatMinorUnits(int minorUnits) {
  final sign = minorUnits < 0 ? '-' : '';
  return '${sign}NPR ${(minorUnits.abs() / 100).toStringAsFixed(2)}';
}

class FinancePage extends ConsumerWidget {
  const FinancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(_balanceStreamProvider);
    final transactions = ref.watch(_transactionsStreamProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Finance')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(Spacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance_wallet, size: 18, color: scheme.primary),
                        const SizedBox(width: Spacing.sm),
                        Text(
                          'BALANCE',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                                letterSpacing: 1.2,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacing.lg),
                    balance.when(
                      loading: () => const SizedBox(
                        height: 36,
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      error: (err, _) => Text('—', style: LifeOSTypography.ledger(context)),
                      data: (value) => Text(
                        _formatMinorUnits(value),
                        style: LifeOSTypography.ledger(
                          context,
                          fontSize: 36,
                          fontWeight: FontWeight.w600,
                        ).copyWith(color: value < 0 ? LifeOSColors.danger : scheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: transactions.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Failed to load transactions: $err')),
              data: (rows) {
                if (rows.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_outlined, size: 40, color: scheme.onSurfaceVariant),
                          const SizedBox(height: Spacing.lg),
                          Text('No transactions yet', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: Spacing.sm),
                          Text(
                            'Tap + to log income or an expense.',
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
                  itemBuilder: (context, i) => _TransactionTile(transaction: rows[i]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'financeFab',
        onPressed: () => showAddTransactionSheet(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction transaction;

  const _TransactionTile({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isIncome = transaction.type == TransactionType.income;
    final color = isIncome ? LifeOSColors.success : LifeOSColors.danger;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.category, style: Theme.of(context).textTheme.bodyLarge),
                if (transaction.note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    transaction.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${_formatMinorUnits(transaction.amountMinorUnits)}',
                style: LifeOSTypography.ledger(context, fontWeight: FontWeight.w600)
                    .copyWith(color: color),
              ),
              const SizedBox(height: 2),
              Text(
                intl.DateFormat.MMMd().format(transaction.timestamp),
                style: LifeOSTypography.ledger(context, fontSize: 11, fontWeight: FontWeight.w400)
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
