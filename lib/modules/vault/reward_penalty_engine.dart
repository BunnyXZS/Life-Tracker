import 'dart:async';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_bus.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';
import 'vault_repository.dart';

const _uuid = Uuid();

/// Reacts to Contract lifecycle events to move money in the Ledger/Vault
/// (§9). The Contract Engine never touches money directly — this is the
/// sole owner of the ledger, kept separately so each can be tested in
/// isolation.
///
/// Invariant: [VaultAccount] balance columns are a cache. Every entry here
/// is also written to [LedgerEntries], which is always reconstructable and
/// always the source of truth if the two ever disagree.
class RewardPenaltyEngine {
  final AppDatabase _db;
  final EventBus _bus;
  final EventStore _eventStore;
  final VaultRepository _vault;
  StreamSubscription<DomainEvent>? _subscription;

  RewardPenaltyEngine(this._db, this._bus, this._eventStore, this._vault);

  void start() {
    _subscription = _bus.stream.listen(_onEvent);
  }

  Future<void> _onEvent(DomainEvent event) async {
    switch (event.type) {
      case EventTypes.contractFulfilled:
        await _handleFulfilled(event);
      case EventTypes.contractBroken:
        await _handleBroken(event);
      case EventTypes.recoveryCompleted:
        await _handleRecovered(event);
    }
  }

  Future<void> _handleFulfilled(DomainEvent event) async {
    final contract = await (_db.select(_db.contracts)..where((c) => c.id.equals(event.entityId)))
        .getSingleOrNull();
    if (contract?.rewardId == null) return;

    await _eventStore.append(DomainEvent(
      type: EventTypes.rewardUnlocked,
      sourceModule: 'vault',
      entityType: 'reward',
      entityId: contract!.rewardId!,
      payload: {'contractId': contract.id},
    ));
  }

  Future<void> _handleBroken(DomainEvent event) async {
    final contract = await (_db.select(_db.contracts)..where((c) => c.id.equals(event.entityId)))
        .getSingleOrNull();
    if (contract?.penaltyId == null) return;

    final penalty = await (_db.select(_db.penalties)
          ..where((p) => p.id.equals(contract!.penaltyId!)))
        .getSingleOrNull();
    final amount = penalty?.amountMinorUnits;
    if (amount == null) return;

    final vault = await _vault.getOrCreateDefault();

    await _db.transaction(() async {
      await _db.into(_db.ledgerEntries).insert(
            LedgerEntriesCompanion.insert(
              id: _uuid.v4(),
              vaultAccountId: vault.id,
              amountMinorUnits: amount,
              direction: LedgerDirection.lock,
              reason: 'penalty',
              relatedContractId: Value(contract!.id),
            ),
          );
      await (_db.update(_db.vaultAccounts)..where((v) => v.id.equals(vault.id))).write(
        VaultAccountsCompanion(
          balanceMinorUnits: Value(vault.balanceMinorUnits - amount),
          lockedBalanceMinorUnits: Value(vault.lockedBalanceMinorUnits + amount),
        ),
      );
    });

    await _eventStore.append(DomainEvent(
      type: EventTypes.penaltyTriggered,
      sourceModule: 'vault',
      entityType: 'penalty',
      entityId: contract!.penaltyId!,
      payload: {'contractId': contract.id, 'amountMinorUnits': amount},
    ));
    await _eventStore.append(DomainEvent(
      type: EventTypes.vaultLocked,
      sourceModule: 'vault',
      entityType: 'vault_account',
      entityId: vault.id,
      payload: {'amountMinorUnits': amount, 'contractId': contract.id},
    ));
  }

  Future<void> _handleRecovered(DomainEvent event) async {
    final contractId = event.entityId;

    final lockEntries = await (_db.select(_db.ledgerEntries)
          ..where((l) =>
              l.relatedContractId.equals(contractId) &
              l.direction.equalsValue(LedgerDirection.lock)))
        .get();
    if (lockEntries.isEmpty) return;

    final lockedTotal = lockEntries.fold<int>(0, (sum, e) => sum + e.amountMinorUnits);
    final releasedTotal = await (_db.select(_db.ledgerEntries)
          ..where((l) =>
              l.relatedContractId.equals(contractId) &
              l.direction.equalsValue(LedgerDirection.release)))
        .get()
        .then((rows) => rows.fold<int>(0, (sum, e) => sum + e.amountMinorUnits));

    final toRelease = lockedTotal - releasedTotal;
    if (toRelease <= 0) return;

    final vaultId = lockEntries.first.vaultAccountId;
    final vault = await (_db.select(_db.vaultAccounts)..where((v) => v.id.equals(vaultId)))
        .getSingle();

    await _db.transaction(() async {
      await _db.into(_db.ledgerEntries).insert(
            LedgerEntriesCompanion.insert(
              id: _uuid.v4(),
              vaultAccountId: vaultId,
              amountMinorUnits: toRelease,
              direction: LedgerDirection.release,
              reason: 'recovery_completed',
              relatedContractId: Value(contractId),
            ),
          );
      await (_db.update(_db.vaultAccounts)..where((v) => v.id.equals(vaultId))).write(
        VaultAccountsCompanion(
          balanceMinorUnits: Value(vault.balanceMinorUnits + toRelease),
          lockedBalanceMinorUnits: Value(vault.lockedBalanceMinorUnits - toRelease),
        ),
      );
    });

    await _eventStore.append(DomainEvent(
      type: EventTypes.vaultUnlocked,
      sourceModule: 'vault',
      entityType: 'vault_account',
      entityId: vaultId,
      payload: {'amountMinorUnits': toRelease, 'contractId': contractId},
    ));
  }

  void dispose() => _subscription?.cancel();
}
