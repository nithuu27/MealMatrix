import 'dart:convert';
import '../network/meal_matrix_api_client.dart';
import '../storage/key_value_store.dart';

/// Persisted mutation awaiting delivery to the Spring Boot REST API.
class PendingSyncOperation {
  const PendingSyncOperation({
    required this.id,
    required this.method,
    required this.path,
    this.payload,
    required this.createdAtIso,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String method; // POST, DELETE
  final String path;
  final Map<String, Object?>? payload;
  final String createdAtIso;
  final int attempts;
  final String? lastError;

  PendingSyncOperation copyWith({int? attempts, String? lastError}) {
    return PendingSyncOperation(
      id: id,
      method: method,
      path: path,
      payload: payload,
      createdAtIso: createdAtIso,
      attempts: attempts ?? this.attempts,
      lastError: lastError,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'method': method,
        'path': path,
        'payload': payload,
        'createdAtIso': createdAtIso,
        'attempts': attempts,
        'lastError': lastError,
      };

  factory PendingSyncOperation.fromJson(Map<String, dynamic> json) {
    final Object? rawPayload = json['payload'];
    return PendingSyncOperation(
      id: json['id'] as String,
      method: json['method'] as String,
      path: json['path'] as String,
      payload: rawPayload is Map<String, dynamic>
          ? Map<String, Object?>.from(rawPayload)
          : null,
      createdAtIso: json['createdAtIso'] as String,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      lastError: json['lastError'] as String?,
    );
  }
}

class SyncFlushResult {
  const SyncFlushResult({
    required this.syncedCount,
    required this.remainingCount,
    required this.stoppedOffline,
    this.lastError,
  });

  final int syncedCount;
  final int remainingCount;
  final bool stoppedOffline;
  final String? lastError;
}

/// Persistent FIFO offline sync queue backed by [KeyValueStore].
///
/// Guarantees:
/// - Never discards unsynchronized mutations on app restart or outage.
/// - Stops immediately on offline/timeout errors to preserve ordering.
/// - Retains 409 conflict items so the user can review them explicitly.
class SyncQueueService {
  SyncQueueService(this._store, {this.storageKey = defaultStorageKey});

  static const String defaultStorageKey = 'mealmatrix_sync_queue_v1';
  final KeyValueStore _store;
  final String storageKey;

  Future<List<PendingSyncOperation>> listPending() async {
    final String? raw = await _store.readString(storageKey);
    if (raw == null || raw.isEmpty) return <PendingSyncOperation>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <PendingSyncOperation>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PendingSyncOperation.fromJson)
          .toList(growable: true);
    } on FormatException {
      return <PendingSyncOperation>[];
    }
  }

  Future<void> _saveAll(List<PendingSyncOperation> ops) async {
    await _store.writeString(
      storageKey,
      jsonEncode(ops.map((o) => o.toJson()).toList(growable: false)),
    );
  }

  Future<void> enqueue(PendingSyncOperation op) async {
    final List<PendingSyncOperation> queue = await listPending();
    queue.add(op);
    await _saveAll(queue);
  }

  Future<void> clearAll() => _store.remove(storageKey);

  Future<SyncFlushResult> flush(
    Future<void> Function(PendingSyncOperation op) dispatch,
  ) async {
    final List<PendingSyncOperation> queue = await listPending();
    if (queue.isEmpty) {
      return const SyncFlushResult(
        syncedCount: 0,
        remainingCount: 0,
        stoppedOffline: false,
      );
    }

    int synced = 0;
    final List<PendingSyncOperation> remaining = <PendingSyncOperation>[];
    bool stoppedOffline = false;
    String? lastError;

    for (int i = 0; i < queue.length; i++) {
      final PendingSyncOperation op = queue[i];
      if (stoppedOffline) {
        remaining.add(op);
        continue;
      }
      try {
        await dispatch(op);
        synced++;
      } on ApiClientException catch (e) {
        lastError = e.message;
        remaining.add(op.copyWith(attempts: op.attempts + 1, lastError: e.message));
        if (e.kind == ApiErrorKind.offline ||
            e.kind == ApiErrorKind.timeout ||
            e.kind == ApiErrorKind.unauthorized ||
            e.kind == ApiErrorKind.serverError) {
          stoppedOffline = true;
        }
      } catch (e) {
        lastError = e.toString();
        remaining.add(op.copyWith(attempts: op.attempts + 1, lastError: lastError));
        stoppedOffline = true;
      }
    }

    await _saveAll(remaining);
    return SyncFlushResult(
      syncedCount: synced,
      remainingCount: remaining.length,
      stoppedOffline: stoppedOffline,
      lastError: lastError,
    );
  }
}
