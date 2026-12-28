import 'dart:convert';
import '../storage/key_value_store.dart';
import 'database_driver.dart';
import 'database_schema.dart';
import 'local_structured_database.dart';

/// Wraps [LocalStructuredDatabase] with serialized snapshot persistence into
/// any [KeyValueStore] (for example [SharedPreferencesKeyValueStore]) so all
/// 19 local tables survive app restarts on both Android and Flutter Web.
///
/// Transaction safety: writes made inside [runTransaction] are persisted only
/// after the transaction completes without throwing, so a rollback never
/// corrupts stored data.
class PersistedLocalStructuredDatabase implements DatabaseDriver {
  PersistedLocalStructuredDatabase({
    required this.store,
    this.storageKey = defaultStorageKey,
    LocalStructuredDatabase? delegate,
  }) : _delegate = delegate ?? LocalStructuredDatabase();

  static const String defaultStorageKey = 'mealmatrix_structured_db_v2';

  final KeyValueStore store;
  final String storageKey;
  final LocalStructuredDatabase _delegate;

  int _transactionDepth = 0;
  Future<void> _persistChain = Future<void>.value();

  @override
  bool get isOpen => _delegate.isOpen;

  @override
  Future<void> open({
    int targetVersion = MealMatrixSchema.currentVersion,
    List<DatabaseMigration> migrations = const <DatabaseMigration>[],
  }) async {
    await _delegate.open(targetVersion: targetVersion, migrations: migrations);
    final String? raw = await store.readString(storageKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      final int savedVersion = (decoded['schemaVersion'] as num?)?.toInt() ??
          MealMatrixSchema.currentVersion;
      final Object? tablesRaw = decoded['tables'];
      if (tablesRaw is! Map<String, dynamic>) return;

      final Map<String, List<Map<String, Object?>>> snapshot =
          <String, List<Map<String, Object?>>>{};
      for (final String table in MealMatrixSchema.allTables) {
        final Object? rowsRaw = tablesRaw[table];
        if (rowsRaw is List) {
          snapshot[table] = rowsRaw
              .whereType<Map<String, dynamic>>()
              .map((row) => Map<String, Object?>.from(row))
              .toList(growable: false);
        }
      }
      await _delegate.replaceAllTables(
        snapshot,
        schemaVersion: savedVersion,
      );
      if (savedVersion < targetVersion) {
        await DatabaseMigrationRunner.upgrade(
          driver: _delegate,
          currentVersion: savedVersion,
          targetVersion: targetVersion,
          migrations: migrations,
        );
        await _schedulePersist();
      }
    } on FormatException {
      // Corrupt local snapshot is ignored cleanly rather than crashing startup.
    }
  }

  Future<void> _schedulePersist() {
    if (_transactionDepth > 0) return Future<void>.value();
    _persistChain = _persistChain.then((_) async {
      if (!_delegate.isOpen) return;
      final Map<String, List<Map<String, Object?>>> tables =
          await _delegate.exportAllTables();
      final int version = await _delegate.getVersion();
      final String encoded = jsonEncode(<String, Object?>{
        'schemaVersion': version,
        'tables': tables,
      });
      await store.writeString(storageKey, encoded);
    });
    return _persistChain;
  }

  @override
  Future<int> getVersion() => _delegate.getVersion();

  @override
  Future<void> setVersion(int version) async {
    await _delegate.setVersion(version);
    await _schedulePersist();
  }

  @override
  Future<Map<String, Object?>> insert(
    String table,
    Map<String, Object?> row,
  ) async {
    final Map<String, Object?> saved = await _delegate.insert(table, row);
    await _schedulePersist();
    return saved;
  }

  @override
  Future<Map<String, Object?>?> findById(String table, String id) =>
      _delegate.findById(table, id);

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    DatabaseQuery query = const DatabaseQuery(),
  }) =>
      _delegate.query(table, query: query);

  @override
  Future<Map<String, Object?>> update(
    String table,
    String id,
    Map<String, Object?> values,
  ) async {
    final Map<String, Object?> updated = await _delegate.update(table, id, values);
    await _schedulePersist();
    return updated;
  }

  @override
  Future<bool> delete(String table, String id) async {
    final bool deleted = await _delegate.delete(table, id);
    if (deleted) {
      await _schedulePersist();
    }
    return deleted;
  }

  @override
  Future<T> runTransaction<T>(
    Future<T> Function(DatabaseDriver tx) action,
  ) async {
    _transactionDepth++;
    try {
      final T result = await _delegate.runTransaction(action);
      _transactionDepth--;
      await _schedulePersist();
      return result;
    } catch (_) {
      _transactionDepth--;
      rethrow;
    }
  }

  @override
  Future<Map<String, List<Map<String, Object?>>>> exportAllTables() =>
      _delegate.exportAllTables();

  @override
  Future<void> replaceAllTables(
    Map<String, List<Map<String, Object?>>> snapshot, {
    required int schemaVersion,
  }) async {
    await _delegate.replaceAllTables(snapshot, schemaVersion: schemaVersion);
    await _schedulePersist();
  }

  @override
  Future<void> close() async {
    await _persistChain;
    await _delegate.close();
  }
}
