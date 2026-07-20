import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';

const _uuid = Uuid();

class HabitRepository {
  final AppDatabase _db;

  HabitRepository(this._db);

  Stream<List<Habit>> watchAll() => _db.select(_db.habits).watch();

  Future<String> create({
    required String title,
    required Map<String, dynamic> cadence,
    String? contractId,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.habits).insert(
          HabitsCompanion.insert(
            id: id,
            title: title,
            cadenceJson: jsonEncode(cadence),
            contractId: Value(contractId),
          ),
        );
    return id;
  }
}
