import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';

const _uuid = Uuid();

/// LifeOS starts with a single default Account, same rationale as
/// VaultRepository — multi-account UI is a later refinement, not needed
/// for Phase 2's goal of broadening event sources (§14).
class FinanceRepository {
  static const defaultAccountName = 'Primary';

  final AppDatabase _db;

  FinanceRepository(this._db);

  Future<Account> getOrCreateDefaultAccount() async {
    final existing = await (_db.select(_db.accounts)
          ..where((a) => a.name.equals(defaultAccountName)))
        .getSingleOrNull();
    if (existing != null) return existing;

    final id = _uuid.v4();
    await _db.into(_db.accounts).insert(
          AccountsCompanion.insert(id: id, name: defaultAccountName),
        );
    return (_db.select(_db.accounts)..where((a) => a.id.equals(id))).getSingle();
  }

  Stream<List<Transaction>> watchTransactions() {
    return (_db.select(_db.transactions)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .watch();
  }

  /// Balance is always derived from the transaction log, never cached —
  /// same "ledger is truth" invariant as the Vault (§9).
  Stream<int> watchBalanceMinorUnits() {
    return watchTransactions().map((rows) => rows.fold<int>(
          0,
          (total, t) => total + (t.type == TransactionType.income
              ? t.amountMinorUnits
              : -t.amountMinorUnits),
        ));
  }
}
