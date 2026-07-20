import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';

class CheckpointResult {
  final CheckpointOutcome outcome;
  final Map<String, dynamic> expected;
  final Map<String, dynamic> actual;

  CheckpointResult({required this.outcome, required this.expected, required this.actual});
}

/// Strategy interface for scoring one evaluation period of a Contract (§8).
/// New contract shapes are new evaluators, not new ContractEngine code.
abstract class ContractEvaluator {
  Future<CheckpointResult> evaluate({
    required Contract contract,
    required DateTime periodStart,
    required DateTime periodEnd,
    required AppDatabase db,
  });
}

Future<int> _countCompletedLogs(
  AppDatabase db, {
  required String habitId,
  required DateTime periodStart,
  required DateTime periodEnd,
}) async {
  final rows = await (db.select(db.habitLogs)
        ..where((l) =>
            l.habitId.equals(habitId) &
            l.status.equalsValue(HabitLogStatus.completed) &
            l.timestamp.isBiggerOrEqualValue(periodStart) &
            l.timestamp.isSmallerThanValue(periodEnd)))
      .get();
  return rows.length;
}

/// "Do X, N times per period" — e.g. "Run 5km, 3 times per week" (§8, vision doc).
/// Terms (frequencyJson): {"habitId": string, "times": int, "period": "day"|"week"|"month"}
class FrequencyEvaluator implements ContractEvaluator {
  @override
  Future<CheckpointResult> evaluate({
    required Contract contract,
    required DateTime periodStart,
    required DateTime periodEnd,
    required AppDatabase db,
  }) async {
    final terms = jsonDecode(contract.frequencyJson) as Map<String, dynamic>;
    final habitId = terms['habitId'] as String;
    final required = terms['times'] as int;

    final count = await _countCompletedLogs(
      db,
      habitId: habitId,
      periodStart: periodStart,
      periodEnd: periodEnd,
    );

    final outcome = count >= required
        ? CheckpointOutcome.met
        : (count > 0 ? CheckpointOutcome.partial : CheckpointOutcome.missed);

    return CheckpointResult(
      outcome: outcome,
      expected: {'times': required},
      actual: {'times': count},
    );
  }
}

/// "Don't do X for N days" — e.g. "No junk food, 30 days" (§8, vision doc).
/// Terms (targetJson): {"habitId": string} — habitId is the "slip" log the
/// user records when they break abstinence; zero logs in the period == met.
class AbstinenceEvaluator implements ContractEvaluator {
  @override
  Future<CheckpointResult> evaluate({
    required Contract contract,
    required DateTime periodStart,
    required DateTime periodEnd,
    required AppDatabase db,
  }) async {
    final terms = jsonDecode(contract.targetJson) as Map<String, dynamic>;
    final habitId = terms['habitId'] as String;

    final count = await _countCompletedLogs(
      db,
      habitId: habitId,
      periodStart: periodStart,
      periodEnd: periodEnd,
    );

    return CheckpointResult(
      outcome: count == 0 ? CheckpointOutcome.met : CheckpointOutcome.missed,
      expected: {'occurrences': 0},
      actual: {'occurrences': count},
    );
  }
}
