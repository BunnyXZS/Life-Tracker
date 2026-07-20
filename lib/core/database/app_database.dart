import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

/// The single local source of truth for LifeOS (§6, §13 offline-first).
/// Every module reads/writes through this database; there is no server.
@DriftDatabase(
  tables: [
    Events,
    EventSubscriberCursors,
    Contracts,
    ContractCheckpoints,
    RecoveryActions,
    VaultAccounts,
    LedgerEntries,
    TimelineEntries,
    Habits,
    HabitLogs,
    Rewards,
    Penalties,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'lifeos.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
