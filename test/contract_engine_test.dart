import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/events/event_bus.dart';
import 'package:lifeos/core/events/event_store.dart';
import 'package:lifeos/modules/contracts/contract_engine.dart';
import 'package:lifeos/modules/contracts/contract_repository.dart';
import 'package:lifeos/modules/habits/habit_repository.dart';
import 'package:lifeos/modules/habits/habit_service.dart';
import 'package:lifeos/modules/vault/reward_penalty_engine.dart';
import 'package:lifeos/modules/vault/vault_repository.dart';

/// End-to-end proof of the Phase 1 core loop: a Frequency contract that
/// gets fulfilled unlocks its reward event, and one that breaches locks
/// its penalty into the Vault — then a completed recovery releases it.
/// See docs/ARCHITECTURE.md §8, §9.
void main() {
  late AppDatabase db;
  late EventBus bus;
  late EventStore eventStore;
  late HabitRepository habitRepo;
  late HabitService habitService;
  late ContractRepository contractRepo;
  late VaultRepository vaultRepo;
  late RewardPenaltyEngine rewardPenaltyEngine;

  DateTime fakeNow = DateTime(2026, 1, 1);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    bus = EventBus();
    eventStore = EventStore(db, bus);
    habitRepo = HabitRepository(db);
    habitService = HabitService(db, eventStore);
    contractRepo = ContractRepository(db, eventStore);
    vaultRepo = VaultRepository(db);
    rewardPenaltyEngine = RewardPenaltyEngine(db, bus, eventStore, vaultRepo);
    rewardPenaltyEngine.start();
  });

  tearDown(() async {
    rewardPenaltyEngine.dispose();
    bus.dispose();
    await db.close();
  });

  test('a fulfilled frequency contract emits reward.unlocked', () async {
    final habitId = await habitRepo.create(title: 'Run 5km', cadence: {'period': 'day'});

    await contractRepo.create(
      title: 'Run 5km daily',
      type: ContractType.habitBound,
      frequency: {'habitId': habitId, 'times': 1, 'period': 'day'},
      target: {'habitId': habitId},
      rewardId: 'reward-1',
      startDate: fakeNow,
      endDate: fakeNow.add(const Duration(days: 1)),
    );
    await db.into(db.rewards).insert(
          RewardsCompanion.insert(
            id: 'reward-1',
            description: 'Movie night',
            valueType: RewardValueType.experiential,
          ),
        );

    await habitService.logCompletion(habitId, timestamp: fakeNow);

    final rewardEvents = <String>[];
    final sub = bus.stream.listen((e) {
      if (e.type == 'reward.unlocked') rewardEvents.add(e.entityId);
    });

    final engine = ContractEngine(db, eventStore, clock: () => fakeNow.add(const Duration(days: 1)));
    await engine.evaluateAll();
    await Future<void>.delayed(Duration.zero); // let async event listeners run

    final contract = await db.select(db.contracts).getSingle();
    expect(contract.status, ContractStatus.fulfilled);
    expect(rewardEvents, ['reward-1']);

    await sub.cancel();
  });

  test('a breached contract locks its penalty, recovery releases it', () async {
    final habitId = await habitRepo.create(title: 'Run 5km', cadence: {'period': 'day'});

    await contractRepo.create(
      title: 'Run 5km daily',
      type: ContractType.habitBound,
      frequency: {'habitId': habitId, 'times': 1, 'period': 'day'},
      target: {'habitId': habitId},
      penaltyId: 'penalty-1',
      recoveryPolicy: {'description': 'Extra run', 'requiredCount': 1, 'deadlineDays': 7},
      startDate: fakeNow,
    );
    await db.into(db.penalties).insert(
          PenaltiesCompanion.insert(
            id: 'penalty-1',
            description: 'Lock NPR 1000',
            unit: PenaltyUnit.currency,
            amountMinorUnits: const Value(100000),
          ),
        );

    // No habit check-in logged — the period closes missed.
    final engine = ContractEngine(db, eventStore, clock: () => fakeNow.add(const Duration(days: 1)));
    await engine.evaluateAll();
    await Future<void>.delayed(Duration.zero);

    var contract = await db.select(db.contracts).getSingle();
    expect(contract.status, ContractStatus.recovering);

    final vaultAfterBreach = await vaultRepo.getOrCreateDefault();
    expect(vaultAfterBreach.lockedBalanceMinorUnits, 100000);
    expect(vaultAfterBreach.balanceMinorUnits, -100000);

    final recoveryAction = await db.select(db.recoveryActions).getSingle();
    await engine.completeRecoveryStep(recoveryAction.id);
    await Future<void>.delayed(Duration.zero);

    contract = await db.select(db.contracts).getSingle();
    expect(contract.status, ContractStatus.active);

    final vaultAfterRecovery = await vaultRepo.getOrCreateDefault();
    expect(vaultAfterRecovery.lockedBalanceMinorUnits, 0);
    expect(vaultAfterRecovery.balanceMinorUnits, 0);
  });
}
