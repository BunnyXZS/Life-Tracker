import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'events/event_bus.dart';
import 'events/event_store.dart';
import '../modules/contracts/contract_engine.dart';
import '../modules/contracts/contract_repository.dart';
import '../modules/finance/finance_repository.dart';
import '../modules/finance/finance_service.dart';
import '../modules/goals/goal_repository.dart';
import '../modules/goals/goal_service.dart';
import '../modules/habits/habit_repository.dart';
import '../modules/habits/habit_service.dart';
import '../modules/journal/journal_repository.dart';
import '../modules/journal/journal_service.dart';
import '../modules/timeline/timeline_projector.dart';
import '../modules/vault/reward_penalty_engine.dart';
import '../modules/vault/vault_repository.dart';

/// The single local database instance for the app's lifetime (§6, §13).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// In-process pub/sub for live event dispatch (§7).
final eventBusProvider = Provider<EventBus>((ref) {
  final bus = EventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// The only entry point modules should use to record a fact (§7).
final eventStoreProvider = Provider<EventStore>((ref) {
  return EventStore(ref.watch(appDatabaseProvider), ref.watch(eventBusProvider));
});

/// Projects events into the Timeline read-model as they arrive (§11).
final timelineProjectorProvider = Provider<TimelineProjector>((ref) {
  final projector = TimelineProjector(
    ref.watch(appDatabaseProvider),
    ref.watch(eventBusProvider),
  );
  projector.start();
  ref.onDispose(projector.dispose);
  return projector;
});

final contractRepositoryProvider = Provider<ContractRepository>((ref) {
  return ContractRepository(ref.watch(appDatabaseProvider), ref.watch(eventStoreProvider));
});

/// The Contract state machine (§8). Call `evaluateAll()` on app start and
/// via a manual trigger until real background scheduling exists (§13).
final contractEngineProvider = Provider<ContractEngine>((ref) {
  return ContractEngine(ref.watch(appDatabaseProvider), ref.watch(eventStoreProvider));
});

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository(ref.watch(appDatabaseProvider));
});

final habitServiceProvider = Provider<HabitService>((ref) {
  return HabitService(ref.watch(appDatabaseProvider), ref.watch(eventStoreProvider));
});

final vaultRepositoryProvider = Provider<VaultRepository>((ref) {
  return VaultRepository(ref.watch(appDatabaseProvider));
});

/// Reacts to Contract lifecycle events to move money in the Ledger/Vault (§9).
final rewardPenaltyEngineProvider = Provider<RewardPenaltyEngine>((ref) {
  final engine = RewardPenaltyEngine(
    ref.watch(appDatabaseProvider),
    ref.watch(eventBusProvider),
    ref.watch(eventStoreProvider),
    ref.watch(vaultRepositoryProvider),
  );
  engine.start();
  ref.onDispose(engine.dispose);
  return engine;
});

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(ref.watch(appDatabaseProvider));
});

final financeServiceProvider = Provider<FinanceService>((ref) {
  return FinanceService(
    ref.watch(appDatabaseProvider),
    ref.watch(eventStoreProvider),
    ref.watch(financeRepositoryProvider),
  );
});

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  return GoalRepository(ref.watch(appDatabaseProvider));
});

final goalServiceProvider = Provider<GoalService>((ref) {
  return GoalService(ref.watch(appDatabaseProvider), ref.watch(eventStoreProvider));
});

final journalRepositoryProvider = Provider<JournalRepository>((ref) {
  return JournalRepository(ref.watch(appDatabaseProvider));
});

final journalServiceProvider = Provider<JournalService>((ref) {
  return JournalService(ref.watch(appDatabaseProvider), ref.watch(eventStoreProvider));
});
