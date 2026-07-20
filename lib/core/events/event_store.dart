import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'domain_event.dart';
import 'event_bus.dart';

/// Writes events to the durable `events` log and fans them out on the
/// [EventBus] (§7). This is the only way any module should create an event —
/// never insert into the `events` table directly.
class EventStore {
  final AppDatabase _db;
  final EventBus _bus;

  EventStore(this._db, this._bus);

  Future<void> append(DomainEvent event) async {
    await _db.into(_db.events).insert(
          EventsCompanion.insert(
            id: event.id,
            type: event.type,
            occurredAt: event.occurredAt,
            sourceModule: event.sourceModule,
            entityType: event.entityType,
            entityId: event.entityId,
            payloadJson: event.payloadJson,
            schemaVersion: Value(event.schemaVersion),
          ),
        );
    _bus.publish(event);
  }

  /// Catch-up pass for a subscriber that may have missed events written
  /// while it wasn't running (e.g. app was closed). Replays everything
  /// after the subscriber's stored watermark, then advances it.
  Future<List<DomainEvent>> replayUnconsumed(String subscriberName) async {
    final cursor = await (_db.select(_db.eventSubscriberCursors)
          ..where((c) => c.subscriberName.equals(subscriberName)))
        .getSingleOrNull();

    final query = _db.select(_db.events)
      ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]);

    if (cursor?.lastProcessedEventId != null) {
      final lastRow = await (_db.select(_db.events)
            ..where((e) => e.id.equals(cursor!.lastProcessedEventId!)))
          .getSingleOrNull();
      if (lastRow != null) {
        query.where((e) => e.createdAt.isBiggerThanValue(lastRow.createdAt));
      }
    }

    final rows = await query.get();
    if (rows.isEmpty) return const [];

    await _db.into(_db.eventSubscriberCursors).insertOnConflictUpdate(
          EventSubscriberCursorsCompanion.insert(
            subscriberName: subscriberName,
            lastProcessedEventId: Value(rows.last.id),
          ),
        );

    return rows
        .map((row) => DomainEvent(
              id: row.id,
              type: row.type,
              occurredAt: row.occurredAt,
              sourceModule: row.sourceModule,
              entityType: row.entityType,
              entityId: row.entityId,
              payload: DomainEvent.decodePayload(row.payloadJson),
              schemaVersion: row.schemaVersion,
            ))
        .toList();
  }
}
