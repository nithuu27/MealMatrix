import 'database_driver.dart';
import 'database_schema.dart';

/// Pure-Dart relational database engine enforcing all 19 MealMatrix tables,
/// unique constraints, foreign-key referential integrity (`CASCADE` /
/// `RESTRICT` / `SET NULL`), transactions with rollback, and versioned
/// migrations.
///
/// NOTE: This driver stores records in memory for host unit tests and pre-SDK
/// scaffolding. Wire a `sqflite` (Android) / `sqflite_common_ffi_web` (Web)
/// implementation of [DatabaseDriver] before shipping so records persist across
/// app restarts.
class LocalStructuredDatabase implements DatabaseDriver {
  Map<String, Map<String, Map<String, Object?>>> _tables =
      <String, Map<String, Map<String, Object?>>>{};
  int _version = 0;
  bool _isOpen = false;

  @override
  bool get isOpen => _isOpen;

  @override
  Future<void> open({
    int targetVersion = MealMatrixSchema.currentVersion,
    List<DatabaseMigration> migrations = const <DatabaseMigration>[],
  }) async {
    for (final String table in MealMatrixSchema.allTables) {
      _tables.putIfAbsent(table, () => <String, Map<String, Object?>>{});
    }
    _isOpen = true;

    if (_version == 0) {
      _version = targetVersion;
      return;
    }

    if (_version < targetVersion) {
      await DatabaseMigrationRunner.upgrade(
        driver: this,
        currentVersion: _version,
        targetVersion: targetVersion,
        migrations: migrations,
      );
    }
  }

  void _requireOpen() {
    if (!_isOpen) {
      throw const MealMatrixDbException(
        DbErrorCode.notOpen,
        'Database must be opened before running operations.',
      );
    }
  }

  Map<String, Map<String, Object?>> _table(String name) {
    _requireOpen();
    return _tables.putIfAbsent(name, () => <String, Map<String, Object?>>{});
  }

  @override
  Future<int> getVersion() async {
    _requireOpen();
    return _version;
  }

  @override
  Future<void> setVersion(int version) async {
    _requireOpen();
    _version = version;
  }

  void _assertForeignKeysExist(String table, Map<String, Object?> row) {
    final List<ForeignKeyRule>? rules = MealMatrixSchema.foreignKeys[table];
    if (rules == null) return;
    for (final ForeignKeyRule rule in rules) {
      final Object? fkValue = row[rule.column];
      if (fkValue == null) continue;
      final String parentId = fkValue.toString();
      if (!(_tables[rule.parentTable]?.containsKey(parentId) ?? false)) {
        throw MealMatrixDbException(
          DbErrorCode.foreignKeyViolation,
          'Referenced record missing in ${rule.parentTable} for '
          '$table.${rule.column}.',
        );
      }
    }
  }

  void _assertUniqueConstraints(
    String table,
    Map<String, Object?> row, {
    String? ignoreId,
  }) {
    final List<List<String>>? constraints =
        MealMatrixSchema.uniqueConstraints[table];
    if (constraints == null) return;

    final Map<String, Map<String, Object?>> rows = _table(table);
    for (final List<String> columns in constraints) {
      for (final MapEntry<String, Map<String, Object?>> entry in rows.entries) {
        if (ignoreId != null && entry.key == ignoreId) continue;
        final bool allMatch = columns.every((col) {
          final Object? a = entry.value[col];
          final Object? b = row[col];
          if (a is String && b is String) {
            return a.toLowerCase() == b.toLowerCase();
          }
          return a == b;
        });
        if (allMatch) {
          throw MealMatrixDbException(
            DbErrorCode.duplicateKey,
            'Duplicate record violates unique constraint on '
            '$table(${columns.join(", ")}).',
          );
        }
      }
    }
  }

  @override
  Future<Map<String, Object?>> insert(
    String table,
    Map<String, Object?> row,
  ) async {
    final Map<String, Map<String, Object?>> target = _table(table);
    final Object? idRaw = row['id'];
    if (idRaw == null || idRaw.toString().trim().isEmpty) {
      throw MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Record inserted into $table must have a non-empty id.',
      );
    }
    final String id = idRaw.toString();
    if (target.containsKey(id)) {
      throw MealMatrixDbException(
        DbErrorCode.duplicateKey,
        'A record with this id already exists in $table.',
      );
    }

    final Map<String, Object?> copy = Map<String, Object?>.from(row);
    _assertForeignKeysExist(table, copy);
    _assertUniqueConstraints(table, copy);
    target[id] = copy;
    return Map<String, Object?>.from(copy);
  }

  @override
  Future<Map<String, Object?>?> findById(String table, String id) async {
    final Map<String, Object?>? row = _table(table)[id];
    return row == null ? null : Map<String, Object?>.from(row);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    DatabaseQuery query = const DatabaseQuery(),
  }) async {
    final Iterable<Map<String, Object?>> all = _table(table).values;
    List<Map<String, Object?>> filtered = all.where((row) {
      for (final MapEntry<String, Object?> entry in query.equals.entries) {
        if (row[entry.key] != entry.value) return false;
      }
      final String? needle = query.searchTerm?.trim().toLowerCase();
      if (needle != null && needle.isNotEmpty && query.searchColumns.isNotEmpty) {
        final bool anyHit = query.searchColumns.any((col) {
          final Object? val = row[col];
          return val != null && val.toString().toLowerCase().contains(needle);
        });
        if (!anyHit) return false;
      }
      return true;
    }).toList(growable: true);

    if (query.sortBy != null && query.sortBy!.isNotEmpty) {
      final String col = query.sortBy!;
      filtered.sort((a, b) {
        final Object? av = a[col];
        final Object? bv = b[col];
        int cmp;
        if (av == null && bv == null) {
          cmp = 0;
        } else if (av == null) {
          cmp = -1;
        } else if (bv == null) {
          cmp = 1;
        } else if (av is Comparable && bv is Comparable) {
          cmp = av.compareTo(bv);
        } else {
          cmp = av.toString().compareTo(bv.toString());
        }
        return query.descending ? -cmp : cmp;
      });
    }

    if (query.offset > 0) {
      if (query.offset >= filtered.length) return <Map<String, Object?>>[];
      filtered = filtered.sublist(query.offset);
    }
    if (query.limit != null && query.limit! >= 0 && filtered.length > query.limit!) {
      filtered = filtered.sublist(0, query.limit!);
    }

    return filtered
        .map((row) => Map<String, Object?>.from(row))
        .toList(growable: false);
  }

  @override
  Future<Map<String, Object?>> update(
    String table,
    String id,
    Map<String, Object?> values,
  ) async {
    final Map<String, Map<String, Object?>> target = _table(table);
    final Map<String, Object?>? existing = target[id];
    if (existing == null) {
      throw MealMatrixDbException(
        DbErrorCode.notFound,
        'Record not found in $table for update.',
      );
    }

    final Map<String, Object?> merged = Map<String, Object?>.from(existing)
      ..addAll(values)
      ..['id'] = id;
    _assertForeignKeysExist(table, merged);
    _assertUniqueConstraints(table, merged, ignoreId: id);
    target[id] = merged;
    return Map<String, Object?>.from(merged);
  }

  @override
  Future<bool> delete(String table, String id) async {
    final Map<String, Map<String, Object?>> target = _table(table);
    if (!target.containsKey(id)) return false;

    // Enforce RESTRICT rules before removing anything.
    for (final MapEntry<String, List<ForeignKeyRule>> entry
        in MealMatrixSchema.foreignKeys.entries) {
      final String childTable = entry.key;
      for (final ForeignKeyRule rule in entry.value) {
        if (rule.parentTable != table) continue;
        if (rule.onDelete != ForeignKeyAction.restrict) continue;
        final bool referenced = (_tables[childTable]?.values ?? const [])
            .any((row) => row[rule.column]?.toString() == id);
        if (referenced) {
          throw MealMatrixDbException(
            DbErrorCode.foreignKeyViolation,
            'Cannot delete record from $table while referenced by $childTable.',
          );
        }
      }
    }

    target.remove(id);

    // Apply CASCADE and SET NULL rules recursively.
    for (final MapEntry<String, List<ForeignKeyRule>> entry
        in MealMatrixSchema.foreignKeys.entries) {
      final String childTable = entry.key;
      for (final ForeignKeyRule rule in entry.value) {
        if (rule.parentTable != table) continue;
        final Map<String, Map<String, Object?>>? children = _tables[childTable];
        if (children == null) continue;

        final List<String> matchingIds = children.entries
            .where((e) => e.value[rule.column]?.toString() == id)
            .map((e) => e.key)
            .toList(growable: false);

        for (final String childId in matchingIds) {
          if (rule.onDelete == ForeignKeyAction.cascade) {
            await delete(childTable, childId);
          } else if (rule.onDelete == ForeignKeyAction.setNull) {
            children[childId]![rule.column] = null;
          }
        }
      }
    }
    return true;
  }

  Map<String, Map<String, Map<String, Object?>>> _cloneTables() {
    final Map<String, Map<String, Map<String, Object?>>> snapshot =
        <String, Map<String, Map<String, Object?>>>{};
    for (final MapEntry<String, Map<String, Map<String, Object?>>> t
        in _tables.entries) {
      snapshot[t.key] = <String, Map<String, Object?>>{
        for (final MapEntry<String, Map<String, Object?>> row in t.value.entries)
          row.key: Map<String, Object?>.from(row.value),
      };
    }
    return snapshot;
  }

  @override
  Future<T> runTransaction<T>(
    Future<T> Function(DatabaseDriver tx) action,
  ) async {
    _requireOpen();
    final Map<String, Map<String, Map<String, Object?>>> backup = _cloneTables();
    final int versionBackup = _version;
    try {
      return await action(this);
    } catch (_) {
      _tables = backup;
      _version = versionBackup;
      rethrow;
    }
  }

  @override
  Future<Map<String, List<Map<String, Object?>>>> exportAllTables() async {
    _requireOpen();
    return <String, List<Map<String, Object?>>>{
      for (final String table in MealMatrixSchema.allTables)
        table: (_tables[table]?.values ?? const <Map<String, Object?>>[])
            .map((row) => Map<String, Object?>.from(row))
            .toList(growable: false),
    };
  }

  @override
  Future<void> replaceAllTables(
    Map<String, List<Map<String, Object?>>> snapshot, {
    required int schemaVersion,
  }) async {
    await runTransaction<void>((tx) async {
      final Map<String, Map<String, Map<String, Object?>>> fresh =
          <String, Map<String, Map<String, Object?>>>{
        for (final String table in MealMatrixSchema.allTables)
          table: <String, Map<String, Object?>>{},
      };
      _tables = fresh;
      for (final String table in MealMatrixSchema.allTables) {
        final List<Map<String, Object?>> rows =
            snapshot[table] ?? const <Map<String, Object?>>[];
        for (final Map<String, Object?> row in rows) {
          await tx.insert(table, row);
        }
      }
      await tx.setVersion(schemaVersion);
    });
  }

  @override
  Future<void> close() async {
    _isOpen = false;
  }
}
