import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'events/event_bus.dart';
import 'events/event_store.dart';
import '../modules/timeline/timeline_projector.dart';

/// The single local database instance for the app's lifetime (§6, §13).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// In-process pub/sub for live event dispatch (§7).
final eventBusProvider = Provider<EventBus>((ref) {
  final bus = EventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

/// The only entry point modules should use to record a fact (§7).
final eventStoreProvider = Provider<EventStore>((ref) {
  return EventStore(ref.watch(appDatabaseProvider), ref.watch(eventBusProvider));
});

/// Projects events into the Timeline read-model as they arrive (§11).
final timelineProjectorProvider = Provider<TimelineProjector>((ref) {
  final projector = TimelineProjector(
    ref.watch(appDatabaseProvider),
    ref.watch(eventBusProvider),
  );
  projector.start();
  ref.onDispose(projector.dispose);
  return projector;
});
