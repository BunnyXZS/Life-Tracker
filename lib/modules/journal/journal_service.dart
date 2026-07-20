import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';

const _uuid = Uuid();

class JournalService {
  final AppDatabase _db;
  final EventStore _eventStore;

  JournalService(this._db, this._eventStore);

  Future<void> createEntry({required String body, String? mood}) async {
    final id = _uuid.v4();

    await _db.into(_db.journalEntries).insert(
          JournalEntriesCompanion.insert(id: id, body: body, mood: Value(mood)),
        );

    await _eventStore.append(DomainEvent(
      type: EventTypes.journalEntryCreated,
      sourceModule: 'journal',
      entityType: 'journal_entry',
      entityId: id,
      payload: {'mood': ?mood},
    ));
  }
}
