import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';

class JournalRepository {
  final AppDatabase _db;

  JournalRepository(this._db);

  Stream<List<JournalEntry>> watchAll() {
    return (_db.select(_db.journalEntries)
          ..orderBy([(j) => OrderingTerm.desc(j.timestamp)]))
        .watch();
  }
}
