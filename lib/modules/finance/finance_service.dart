import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';
import 'finance_repository.dart';

const _uuid = Uuid();

/// Records a Finance transaction and emits the corresponding fact (§4).
/// This is the event source Phase 2 exists to broaden — a future Contract
/// evaluator can subscribe to `expense.created` for spending-based
/// abstinence/threshold contracts without Finance knowing Contracts exist.
class FinanceService {
  final AppDatabase _db;
  final EventStore _eventStore;
  final FinanceRepository _repository;

  FinanceService(this._db, this._eventStore, this._repository);

  Future<void> recordTransaction({
    required TransactionType type,
    required int amountMinorUnits,
    required String category,
    String? note,
    DateTime? timestamp,
  }) async {
    final account = await _repository.getOrCreateDefaultAccount();
    final id = _uuid.v4();

    await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            id: id,
            accountId: account.id,
            type: type,
            amountMinorUnits: amountMinorUnits,
            category: category,
            note: Value(note),
            timestamp: Value(timestamp ?? DateTime.now()),
          ),
        );

    await _eventStore.append(DomainEvent(
      type: type == TransactionType.income
          ? EventTypes.incomeCreated
          : EventTypes.expenseCreated,
      sourceModule: 'finance',
      entityType: 'transaction',
      entityId: id,
      payload: {
        'amountMinorUnits': amountMinorUnits,
        'category': category,
        'note': ?note,
      },
    ));
  }
}
