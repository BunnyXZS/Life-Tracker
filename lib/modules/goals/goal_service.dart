import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_store.dart';
import '../../core/events/event_types.dart';

const _uuid = Uuid();

class GoalService {
  final AppDatabase _db;
  final EventStore _eventStore;

  GoalService(this._db, this._eventStore);

  Future<String> create({
    required String title,
    required GoalHorizon horizon,
    required String targetMetric,
    required double targetValue,
    String? parentGoalId,
  }) async {
    final id = _uuid.v4();

    await _db.into(_db.goals).insert(
          GoalsCompanion.insert(
            id: id,
            title: title,
            horizon: horizon,
            targetMetric: targetMetric,
            targetValue: targetValue,
            status: GoalStatus.active,
            parentGoalId: Value(parentGoalId),
          ),
        );

    await _eventStore.append(DomainEvent(
      type: EventTypes.goalCreated,
      sourceModule: 'goals',
      entityType: 'goal',
      entityId: id,
      payload: {'title': title, 'horizon': horizon.name, 'targetValue': targetValue},
    ));

    return id;
  }

  /// Updates progress and, when the target is reached, transitions the
  /// Goal to `achieved` and emits `goal.achieved` in the same call — the
  /// Contract Engine's "emit lifecycle events, never mixed concerns"
  /// principle (§8) applied here too: progress and achievement are
  /// distinct facts even though this one action can cause both.
  Future<void> updateProgress(String goalId, double newValue) async {
    final goal = await (_db.select(_db.goals)..where((g) => g.id.equals(goalId))).getSingle();

    await (_db.update(_db.goals)..where((g) => g.id.equals(goalId))).write(
      GoalsCompanion(currentValue: Value(newValue)),
    );

    await _eventStore.append(DomainEvent(
      type: EventTypes.goalProgressUpdated,
      sourceModule: 'goals',
      entityType: 'goal',
      entityId: goalId,
      payload: {'currentValue': newValue, 'targetValue': goal.targetValue},
    ));

    if (newValue >= goal.targetValue && goal.status == GoalStatus.active) {
      await (_db.update(_db.goals)..where((g) => g.id.equals(goalId))).write(
        const GoalsCompanion(status: Value(GoalStatus.achieved)),
      );
      await _eventStore.append(DomainEvent(
        type: EventTypes.goalAchieved,
        sourceModule: 'goals',
        entityType: 'goal',
        entityId: goalId,
        payload: {'title': goal.title},
      ));
    }
  }
}
