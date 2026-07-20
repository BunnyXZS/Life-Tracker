import 'dart:convert';

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// The envelope for every fact that happens in LifeOS (§7).
///
/// Events are facts, not commands — name types in the past tense
/// (e.g. `contract.broken`, not `break_contract`). This class is the
/// in-memory counterpart of a row in the `events` table; the two must
/// stay in lockstep since the table is the durable log this is replayed
/// from on cold start.
class DomainEvent {
  final String id;
  final String type;
  final DateTime occurredAt;
  final String sourceModule;
  final String entityType;
  final String entityId;
  final Map<String, dynamic> payload;
  final int schemaVersion;

  DomainEvent({
    String? id,
    required this.type,
    DateTime? occurredAt,
    required this.sourceModule,
    required this.entityType,
    required this.entityId,
    Map<String, dynamic>? payload,
    this.schemaVersion = 1,
  })  : id = id ?? _uuid.v4(),
        occurredAt = occurredAt ?? DateTime.now(),
        payload = payload ?? const {};

  String get payloadJson => jsonEncode(payload);

  static Map<String, dynamic> decodePayload(String json) =>
      jsonDecode(json) as Map<String, dynamic>;
}
