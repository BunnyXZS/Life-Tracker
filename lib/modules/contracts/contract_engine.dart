import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';
import 'contract_evaluators.dart';
import 'contract_period.dart';

const _uuid = Uuid();

/// The state machine at LifeOS's core (§8).
///
/// [evaluateAll] should run whenever a period boundary might have passed —
/// on app start and via a manual trigger for now. Real background scheduling
/// (§13: WorkManager-equivalent, no server-side cron) is a later phase; this
/// engine's logic doesn't change when that scheduling arrives, only what
/// calls it.
///
/// This engine only emits lifecycle events — it never touches money or
/// rewards directly. [RewardPenaltyEngine] reacts to those events instead,
/// so each can be tested and reasoned about in isolation.
class ContractEngine {
  final AppDatabase _db;
  final EventStore _eventStore;
  final DateTime Function() _clock;

  ContractEngine(this._db, this._eventStore, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  Future<void> evaluateAll() async {
    final active = await (_db.select(_db.contracts)
          ..where((c) => c.status.equalsValue(ContractStatus.active)))
        .get();
    for (final contract in active) {
      await _evaluateContract(contract);
    }
  }

  Future<void> _evaluateContract(Contract contract) async {
    final frequencyTerms = jsonDecode(contract.frequencyJson) as Map<String, dynamic>;
    final period = periodFromString(frequencyTerms['period'] as String? ?? 'week');

    final lastCheckpoint = await (_db.select(_db.contractCheckpoints)
          ..where((cp) => cp.contractId.equals(contract.id))
          ..orderBy([(cp) => OrderingTerm.desc(cp.periodEnd)])
          ..limit(1))
        .getSingleOrNull();

    final periodStart = lastCheckpoint?.periodEnd ?? contract.startDate;
    final periodEnd = periodEndFor(periodStart, period);

    if (_clock().isBefore(periodEnd)) return; // period still open

    final evaluator = _evaluatorFor(contract.type);
    final result = await evaluator.evaluate(
      contract: contract,
      periodStart: periodStart,
      periodEnd: periodEnd,
      db: _db,
    );

    final checkpointId = _uuid.v4();
    await _db.into(_db.contractCheckpoints).insert(
          ContractCheckpointsCompanion.insert(
            id: checkpointId,
            contractId: contract.id,
            periodStart: periodStart,
            periodEnd: periodEnd,
            expectedJson: jsonEncode(result.expected),
            actualJson: jsonEncode(result.actual),
            outcome: result.outcome,
          ),
        );

    if (result.outcome == CheckpointOutcome.met) {
      await _eventStore.append(DomainEvent(
        type: EventTypes.contractCheckpointMet,
        sourceModule: 'contracts',
        entityType: 'contract',
        entityId: contract.id,
        payload: {'checkpointId': checkpointId, ...result.actual},
      ));

      final termComplete =
          contract.endDate != null && !periodEnd.isBefore(contract.endDate!);
      if (termComplete) {
        await _updateStatus(contract.id, ContractStatus.fulfilled);
        await _eventStore.append(DomainEvent(
          type: EventTypes.contractFulfilled,
          sourceModule: 'contracts',
          entityType: 'contract',
          entityId: contract.id,
          payload: {'rewardId': contract.rewardId},
        ));
      }
    } else {
      await _eventStore.append(DomainEvent(
        type: EventTypes.contractCheckpointMissed,
        sourceModule: 'contracts',
        entityType: 'contract',
        entityId: contract.id,
        payload: {'checkpointId': checkpointId, 'outcome': result.outcome.name, ...result.actual},
      ));
      await _breach(contract);
    }
  }

  Future<void> _breach(Contract contract) async {
    await _eventStore.append(DomainEvent(
      type: EventTypes.contractBroken,
      sourceModule: 'contracts',
      entityType: 'contract',
      entityId: contract.id,
      payload: {'penaltyId': contract.penaltyId},
    ));

    if (contract.recoveryPolicyJson != null) {
      await _updateStatus(contract.id, ContractStatus.recovering);
      final policy = jsonDecode(contract.recoveryPolicyJson!) as Map<String, dynamic>;
      await _db.into(_db.recoveryActions).insert(
            RecoveryActionsCompanion.insert(
              id: _uuid.v4(),
              contractId: contract.id,
              description: policy['description'] as String? ?? 'Complete recovery actions',
              requiredCount: policy['requiredCount'] as int? ?? 1,
              deadline: _clock().add(Duration(days: policy['deadlineDays'] as int? ?? 7)),
              status: RecoveryStatus.open,
            ),
          );
    } else {
      await _updateStatus(contract.id, ContractStatus.forfeited);
    }
  }

  /// Advances a RecoveryAction; once its required count is met, the Contract
  /// returns to active and `recovery.completed` fires (which is what
  /// [RewardPenaltyEngine] listens for to release locked vault funds).
  Future<void> completeRecoveryStep(String recoveryActionId) async {
    final action = await (_db.select(_db.recoveryActions)
          ..where((r) => r.id.equals(recoveryActionId)))
        .getSingle();

    final newCount = action.completedCount + 1;
    final done = newCount >= action.requiredCount;

    await (_db.update(_db.recoveryActions)..where((r) => r.id.equals(recoveryActionId))).write(
      RecoveryActionsCompanion(
        completedCount: Value(newCount),
        status: Value(done ? RecoveryStatus.completed : RecoveryStatus.open),
      ),
    );

    if (done) {
      await _updateStatus(action.contractId, ContractStatus.active);
      await _eventStore.append(DomainEvent(
        type: EventTypes.recoveryCompleted,
        sourceModule: 'contracts',
        entityType: 'contract',
        entityId: action.contractId,
        payload: {'recoveryActionId': recoveryActionId},
      ));
    }
  }

  Future<void> _updateStatus(String contractId, ContractStatus status) async {
    await (_db.update(_db.contracts)..where((c) => c.id.equals(contractId))).write(
      ContractsCompanion(status: Value(status), updatedAt: Value(_clock())),
    );
  }

  ContractEvaluator _evaluatorFor(ContractType type) {
    switch (type) {
      case ContractType.habitBound:
        return FrequencyEvaluator();
      case ContractType.abstinence:
        return AbstinenceEvaluator();
      case ContractType.outcomeBound:
        throw UnimplementedError(
          'Outcome-bound contracts need Finance module events (Phase 2) '
          'before a ThresholdEvaluator can be added — see docs/ARCHITECTURE.md §8.',
        );
    }
  }
}
