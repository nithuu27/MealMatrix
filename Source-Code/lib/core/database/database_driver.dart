/// Error codes emitted by the MealMatrix database abstraction.
enum DbErrorCode {
  notOpen,
  notFound,
  duplicateKey,
  foreignKeyViolation,
  validationFailed,
  migrationFailed,
  corruptedBackup,
  overwriteNotConfirmed,
  storageError,
}

/// Safe, structured database exception that avoids dumping record payloads.
class MealMatrixDbException implements Exception {
  const MealMatrixDbException(this.code, this.message);

  final DbErrorCode code;
  final String message;

  @override
  String toString() => 'MealMatrixDbException(${code.name}): $message';
}

/// Reusable query specification supporting filtering, search, sorting & paging.
class DatabaseQuery {
  const DatabaseQuery({
    this.equals = const <String, Object?>{},
    this.searchTerm,
    this.searchColumns = const <String>[],
    this.sortBy,
    this.descending = false,
    this.limit,
    this.offset = 0,
  });

  final Map<String, Object?> equals;
  final String? searchTerm;
  final List<String> searchColumns;
  final String? sortBy;
  final bool descending;
  final int? limit;
  final int offset;
}

/// Single versioned schema upgrade step preserving existing records.
class DatabaseMigration {
  const DatabaseMigration({
    required this.fromVersion,
    required this.toVersion,
    required this.description,
    required this.migrate,
  }) : assert(toVersion > fromVersion);

  final int fromVersion;
  final int toVersion;
  final String description;
  final Future<void> Function(DatabaseDriver db) migrate;
}

/// Platform-agnostic local database driver.
///
/// Android attaches `sqflite`, Flutter Web attaches `sqflite_common_ffi_web`
/// (WASM/IndexedDB), and unit tests attach [LocalStructuredDatabase].
abstract interface class DatabaseDriver {
  bool get isOpen;
  Future<void> open({int targetVersion = 1, List<DatabaseMigration> migrations});
  Future<int> getVersion();
  Future<void> setVersion(int version);

  Future<Map<String, Object?>> insert(String table, Map<String, Object?> row);
  Future<Map<String, Object?>?> findById(String table, String id);
  Future<List<Map<String, Object?>>> query(
    String table, {
    DatabaseQuery query = const DatabaseQuery(),
  });
  Future<Map<String, Object?>> update(
    String table,
    String id,
    Map<String, Object?> values,
  );
  Future<bool> delete(String table, String id);

  Future<T> runTransaction<T>(Future<T> Function(DatabaseDriver tx) action);
  Future<Map<String, List<Map<String, Object?>>>> exportAllTables();
  Future<void> replaceAllTables(
    Map<String, List<Map<String, Object?>>> snapshot, {
    required int schemaVersion,
  });
  Future<void> close();
}

/// Executes ordered migrations transactionally without dropping user data.
abstract final class DatabaseMigrationRunner {
  static Future<void> upgrade({
    required DatabaseDriver driver,
    required int currentVersion,
    required int targetVersion,
    required List<DatabaseMigration> migrations,
  }) async {
    if (currentVersion >= targetVersion) return;

    final List<DatabaseMigration> ordered = List<DatabaseMigration>.from(
      migrations,
    )..sort((a, b) => a.fromVersion.compareTo(b.fromVersion));

    int activeVersion = currentVersion;
    while (activeVersion < targetVersion) {
      final int idx = ordered.indexWhere(
        (m) => m.fromVersion == activeVersion && m.toVersion <= targetVersion,
      );
      if (idx == -1) {
        throw MealMatrixDbException(
          DbErrorCode.migrationFailed,
          'Missing database migration step from v$activeVersion toward '
          'v$targetVersion.',
        );
      }

      final DatabaseMigration step = ordered[idx];
      try {
        await driver.runTransaction<void>((tx) async {
          await step.migrate(tx);
          await tx.setVersion(step.toVersion);
        });
        activeVersion = step.toVersion;
      } on MealMatrixDbException {
        rethrow;
      } catch (e) {
        throw MealMatrixDbException(
          DbErrorCode.migrationFailed,
          'Migration v${step.fromVersion} -> v${step.toVersion} failed; '
          'database preserved at v$activeVersion.',
        );
      }
    }
  }
}
