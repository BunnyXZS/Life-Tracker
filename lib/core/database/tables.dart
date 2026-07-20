import 'package:drift/drift.dart';

/// Append-only domain event log — the single source of truth.
/// See docs/ARCHITECTURE.md §6, §7.
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get sourceModule => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get payloadJson => text()();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-subscriber watermark for catch-up replay on cold start (§7).
class EventSubscriberCursors extends Table {
  TextColumn get subscriberName => text()();
  TextColumn get lastProcessedEventId => text().nullable()();

  @override
  Set<Column> get primaryKey => {subscriberName};
}

enum ContractType { habitBound, outcomeBound, abstinence }

enum ContractStatus {
  draft,
  active,
  fulfilled,
  missedPeriod,
  breach,
  recovering,
  recovered,
  forfeited,
  archived,
}

/// A commitment with stakes — the product's core primitive (§5, §8).
class Contracts extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get type => textEnum<ContractType>()();
  TextColumn get status => textEnum<ContractStatus>()();
  TextColumn get frequencyJson => text()();
  TextColumn get targetJson => text()();
  TextColumn get rewardId => text().nullable()();
  TextColumn get penaltyId => text().nullable()();
  TextColumn get recoveryPolicyJson => text().nullable()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

enum CheckpointOutcome { met, missed, partial }

/// One evaluation-period result for a Contract (§8).
class ContractCheckpoints extends Table {
  TextColumn get id => text()();
  TextColumn get contractId => text().references(Contracts, #id)();
  DateTimeColumn get periodStart => dateTime()();
  DateTimeColumn get periodEnd => dateTime()();
  TextColumn get expectedJson => text()();
  TextColumn get actualJson => text()();
  TextColumn get outcome => textEnum<CheckpointOutcome>()();
  DateTimeColumn get evaluatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

enum RecoveryStatus { open, completed, expired }

/// Required actions to clear a breached Contract (§8).
class RecoveryActions extends Table {
  TextColumn get id => text()();
  TextColumn get contractId => text().references(Contracts, #id)();
  TextColumn get description => text()();
  IntColumn get requiredCount => integer()();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get deadline => dateTime()();
  TextColumn get status => textEnum<RecoveryStatus>()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A named pool of stake money/privilege (§9).
class VaultAccounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get balanceMinorUnits => integer().withDefault(const Constant(0))();
  IntColumn get lockedBalanceMinorUnits => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

enum LedgerDirection { lock, release, forfeit, deposit, withdraw }

/// Append-only, truth-source ledger backing every VaultAccount balance (§9).
/// Invariant: balance columns are a cache; this table is always the source of truth.
class LedgerEntries extends Table {
  TextColumn get id => text()();
  TextColumn get vaultAccountId => text().references(VaultAccounts, #id)();
  IntColumn get amountMinorUnits => integer()();
  TextColumn get direction => textEnum<LedgerDirection>()();
  TextColumn get reason => text()();
  TextColumn get relatedContractId => text().nullable()();
  DateTimeColumn get timestamp => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// A recurring commitment's cadence definition (§5). May be linked to a
/// Contract's evaluation terms via the habitId embedded in that Contract's
/// frequencyJson/targetJson.
class Habits extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get cadenceJson => text()();
  TextColumn get contractId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

enum HabitLogStatus { completed, skipped, missed }

class HabitLogs extends Table {
  TextColumn get id => text()();
  TextColumn get habitId => text().references(Habits, #id)();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get status => textEnum<HabitLogStatus>()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

enum RewardValueType { monetary, experiential }

/// Unlocked when its owning Contract is fulfilled (§9).
class Rewards extends Table {
  TextColumn get id => text()();
  TextColumn get description => text()();
  TextColumn get valueType => textEnum<RewardValueType>()();
  IntColumn get valueAmountMinorUnits => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

enum PenaltyUnit { currency, privilege }

/// Triggered when its owning Contract breaches (§9).
class Penalties extends Table {
  TextColumn get id => text()();
  TextColumn get description => text()();
  TextColumn get unit => textEnum<PenaltyUnit>()();
  IntColumn get amountMinorUnits => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A pool of money Finance transactions move in/out of (§6). MVP provisions
/// a single default account; multi-account UI is a later refinement.
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

enum TransactionType { income, expense }

/// Finance's own transaction log — the account balance is always derived
/// by summing these, never stored as a mutable cache (§9's "ledger is
/// truth" invariant applied to Finance).
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get type => textEnum<TransactionType>()();
  IntColumn get amountMinorUnits => integer()();
  TextColumn get category => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get timestamp => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

enum GoalHorizon { short, mid, long }

enum GoalStatus { active, achieved, abandoned }

/// A long-horizon target, optionally nested under a parent Goal (§5).
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get horizon => textEnum<GoalHorizon>()();
  TextColumn get parentGoalId => text().nullable()();
  TextColumn get targetMetric => text()();
  RealColumn get targetValue => real()();
  RealColumn get currentValue => real().withDefault(const Constant(0))();
  TextColumn get status => textEnum<GoalStatus>()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// A free-text reflective entry (§5). Voice/photo attachments are a later
/// refinement (§15 — keep large blobs in the file store, not inline here).
class JournalEntries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get timestamp => dateTime().withDefault(currentDateAndTime)();
  TextColumn get body => text()();
  TextColumn get mood => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Rebuildable read-model projection of Events for the Life Timeline (§11).
class TimelineEntries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get category => text()();
  TextColumn get title => text()();
  TextColumn get summary => text()();
  TextColumn get sourceEventId => text().references(Events, #id)();
  TextColumn get severity => text().withDefault(const Constant('normal'))();

  @override
  Set<Column> get primaryKey => {id};
}
