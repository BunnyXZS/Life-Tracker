import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';

const _uuid = Uuid();

/// LifeOS starts with a single default Vault account (§9). Multiple named
/// vaults are a natural later extension but add no value until there's a
/// reason to keep stakes separate (e.g. per goal).
class VaultRepository {
  static const defaultVaultName = 'Discipline Vault';

  final AppDatabase _db;

  VaultRepository(this._db);

  Stream<VaultAccount?> watchDefault() {
    return (_db.select(_db.vaultAccounts)..where((v) => v.name.equals(defaultVaultName)))
        .watchSingleOrNull();
  }

  Future<VaultAccount> getOrCreateDefault() async {
    final existing = await (_db.select(_db.vaultAccounts)
          ..where((v) => v.name.equals(defaultVaultName)))
        .getSingleOrNull();
    if (existing != null) return existing;

    final id = _uuid.v4();
    await _db.into(_db.vaultAccounts).insert(
          VaultAccountsCompanion.insert(id: id, name: defaultVaultName),
        );
    return (_db.select(_db.vaultAccounts)..where((v) => v.id.equals(id))).getSingle();
  }
}
