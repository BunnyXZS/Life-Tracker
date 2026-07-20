import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';

class GoalRepository {
  final AppDatabase _db;

  GoalRepository(this._db);

  Stream<List<Goal>> watchAll() {
    return (_db.select(_db.goals)..orderBy([(g) => OrderingTerm.asc(g.createdAt)])).watch();
  }
}
