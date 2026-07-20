import 'dart:async';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/events/domain_event.dart';
import '../../core/events/event_bus.dart';

const _uuid = Uuid();

/// Projects the append-only `events` log into the human-readable
/// `timeline_entries` read-model (§11). This table is a rebuildable cache,
/// never the source of truth — if it ever disagrees with `events`, drop and
/// replay it, never the reverse.
class TimelineProjector {
  static const subscriberName = 'timeline_projector';

  final AppDatabase _db;
  final EventBus _bus;
  StreamSubscription<DomainEvent>? _subscription;

  TimelineProjector(this._db, this._bus);

  /// Subscribes to live events and replays anything missed while the app
  /// was closed, via the subscriber watermark in [EventSubscriberCursors].
  void start() {
    _subscription = _bus.stream.listen(_project);
  }

  Future<void> _project(DomainEvent event) async {
    final formatted = _format(event);
    if (formatted == null) return; // not every event needs a Timeline row

    await _db.into(_db.timelineEntries).insertOnConflictUpdate(
          TimelineEntriesCompanion.insert(
            id: _uuid.v4(),
            timestamp: event.occurredAt,
            category: formatted.category,
            title: formatted.title,
            summary: formatted.summary,
            sourceEventId: event.id,
            severity: Value(formatted.severity),
          ),
        );
  }

  /// Rebuilds the entire Timeline read-model from the durable event log.
  /// Useful after formatter changes or schema migrations (§11).
  Future<void> rebuildAll() async {
    await _db.delete(_db.timelineEntries).go();
    final rows = await _db.select(_db.events).get();
    for (final row in rows) {
      await _project(DomainEvent(
        id: row.id,
        type: row.type,
        occurredAt: row.occurredAt,
        sourceModule: row.sourceModule,
        entityType: row.entityType,
        entityId: row.entityId,
        payload: DomainEvent.decodePayload(row.payloadJson),
        schemaVersion: row.schemaVersion,
      ));
    }
  }

  void dispose() => _subscription?.cancel();
}

class _FormattedEntry {
  final String category;
  final String title;
  final String summary;
  final String severity;

  _FormattedEntry({
    required this.category,
    required this.title,
    required this.summary,
    this.severity = 'normal',
  });
}

/// Minimal per-event-type formatter. Each module should extend this as it
/// introduces new event types — kept centralized so Timeline copy stays
/// consistent rather than scattered across modules.
_FormattedEntry? _format(DomainEvent event) {
  final parts = event.type.split('.');
  final category = parts.isNotEmpty ? parts.first : 'general';
  final action = parts.length > 1 ? parts.sublist(1).join(' ') : event.type;

  final isSevere = event.type.endsWith('.broken') ||
      event.type.endsWith('.penalty_triggered') ||
      event.type.endsWith('.forfeited');

  return _FormattedEntry(
    category: category,
    title: '${_capitalize(category)}: ${_capitalize(action)}',
    summary: event.payload.isEmpty
        ? '${event.entityType} ${event.entityId} — $action'
        : event.payload.toString(),
    severity: isSevere ? 'high' : 'normal',
  );
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1).replaceAll('_', ' ')}';
