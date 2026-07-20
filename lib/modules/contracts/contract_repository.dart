import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';

const _uuid = Uuid();

/// CRUD surface for Contracts, used by the UI. Evaluation/lifecycle logic
/// lives in [ContractEngine] — this class only creates and reads (§8).
class ContractRepository {
  final AppDatabase _db;
  final EventStore _eventStore;

  ContractRepository(this._db, this._eventStore);

  Stream<List<Contract>> watchAll() =>
      (_db.select(_db.contracts)..orderBy([(c) => OrderingTerm.desc(c.createdAt)])).watch();

  Future<String> create({
    required String title,
    required ContractType type,
    required Map<String, dynamic> frequency,
    required Map<String, dynamic> target,
    String? rewardId,
    String? penaltyId,
    Map<String, dynamic>? recoveryPolicy,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.contracts).insert(
          ContractsCompanion.insert(
            id: id,
            title: title,
            type: type,
            status: ContractStatus.active,
            frequencyJson: jsonEncode(frequency),
            targetJson: jsonEncode(target),
            rewardId: Value(rewardId),
            penaltyId: Value(penaltyId),
            recoveryPolicyJson: Value(recoveryPolicy == null ? null : jsonEncode(recoveryPolicy)),
            startDate: startDate,
            endDate: Value(endDate),
          ),
        );

    await _eventStore.append(DomainEvent(
      type: EventTypes.contractCreated,
      sourceModule: 'contracts',
      entityType: 'contract',
      entityId: id,
      payload: {'title': title, 'type': type.name},
    ));
    await _eventStore.append(DomainEvent(
      type: EventTypes.contractActivated,
      sourceModule: 'contracts',
      entityType: 'contract',
      entityId: id,
      payload: const {},
    ));

    return id;
  }
}
