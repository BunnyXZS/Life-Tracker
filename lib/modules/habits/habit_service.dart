import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';

const _uuid = Uuid();

/// Logs a habit check-in and emits the corresponding fact (§4). The
/// Contract Engine doesn't subscribe to these directly — it reads
/// HabitLogs when a period closes — but the event still exists so the
/// Timeline and AI Coach (later) can see check-ins as they happen.
class HabitService {
  final AppDatabase _db;
  final EventStore _eventStore;

  HabitService(this._db, this._eventStore);

  Future<void> logCompletion(
    String habitId, {
    HabitLogStatus status = HabitLogStatus.completed,
    String? note,
    DateTime? timestamp,
  }) async {
    final id = _uuid.v4();

    await _db.into(_db.habitLogs).insert(
          HabitLogsCompanion.insert(
            id: id,
            habitId: habitId,
            timestamp: timestamp ?? DateTime.now(),
            status: status,
            note: Value(note),
          ),
        );

    await _eventStore.append(DomainEvent(
      type: status == HabitLogStatus.completed
          ? EventTypes.habitCompleted
          : EventTypes.habitMissed,
      sourceModule: 'habits',
      entityType: 'habit',
      entityId: habitId,
      payload: {'logId': id, 'status': status.name},
    ));
  }
}
