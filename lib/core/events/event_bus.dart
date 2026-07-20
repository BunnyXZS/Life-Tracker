import 'dart:async';

import 'domain_event.dart';

/// In-process pub/sub dispatch for freshly written events (§7).
///
/// This is a live-session convenience layer only — the durable log is the
/// `events` table (see [AppDatabase]/[EventStore]). A module that needs to
/// guarantee it sees every event, including ones written while it wasn't
/// running, must use [EventStore.replayUnconsumed] on startup rather than
/// relying solely on this bus.
class EventBus {
  final _controller = StreamController<DomainEvent>.broadcast();

  Stream<DomainEvent> get stream => _controller.stream;

  Stream<DomainEvent> ofType(String type) =>
      _controller.stream.where((e) => e.type == type);

  void publish(DomainEvent event) => _controller.add(event);

  void dispose() => _controller.close();
}
