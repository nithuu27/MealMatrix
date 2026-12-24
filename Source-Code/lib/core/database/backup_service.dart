import 'dart:convert';
import 'database_driver.dart';
import 'database_schema.dart';

/// Validated metadata extracted from a MealMatrix local backup file.
class BackupValidationResult {
  const BackupValidationResult({
    required this.schemaVersion,
    required this.exportedAtUtc,
    required this.tableRowCounts,
    required this.tables,
  });

  final int schemaVersion;
  final String exportedAtUtc;
  final Map<String, int> tableRowCounts;
  final Map<String, List<Map<String, Object?>>> tables;
}

/// Safe, offline, versioned JSON backup & import foundation.
///
/// - Does NOT perform cloud sync.
/// - Excludes ephemeral session tokens completely.
/// - Refuses to overwrite existing data unless [confirmOverwrite] is `true`.
class MealMatrixBackupService {
  MealMatrixBackupService(this._driver);

  static const String backupFormat = 'mealmatrix_backup';

  final DatabaseDriver _driver;

  Future<String> exportToJson({DateTime? now}) async {
    final int version = await _driver.getVersion();
    final Map<String, List<Map<String, Object?>>> tables =
        await _driver.exportAllTables();
    final Map<String, Object> payload = <String, Object>{
      'format': backupFormat,
      'schema_version': version,
      'exported_at_utc': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'tables': tables,
    };
    return jsonEncode(payload);
  }

  BackupValidationResult validateBackupJson(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const MealMatrixDbException(
        DbErrorCode.corruptedBackup,
        'Backup file is not valid JSON.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const MealMatrixDbException(
        DbErrorCode.corruptedBackup,
        'Backup file structure is invalid.',
      );
    }
    if (decoded['format'] != backupFormat) {
      throw const MealMatrixDbException(
        DbErrorCode.corruptedBackup,
        'Unrecognized backup format.',
      );
    }
    final Object? versionRaw = decoded['schema_version'];
    if (versionRaw is! int ||
        versionRaw < 1 ||
        versionRaw > MealMatrixSchema.currentVersion) {
      throw const MealMatrixDbException(
        DbErrorCode.corruptedBackup,
        'Backup schema version is unsupported by this app version.',
      );
    }
    final Object? tablesRaw = decoded['tables'];
    if (tablesRaw is! Map<String, dynamic>) {
      throw const MealMatrixDbException(
        DbErrorCode.corruptedBackup,
        'Backup is missing table data.',
      );
    }

    final Map<String, List<Map<String, Object?>>> parsed =
        <String, List<Map<String, Object?>>>{};
    final Map<String, int> counts = <String, int>{};

    for (final String table in MealMatrixSchema.allTables) {
      final Object? listRaw = tablesRaw[table];
      if (listRaw == null) {
        parsed[table] = <Map<String, Object?>>[];
        counts[table] = 0;
        continue;
      }
      if (listRaw is! List) {
        throw MealMatrixDbException(
          DbErrorCode.corruptedBackup,
          'Backup table "$table" has an invalid format.',
        );
      }
      final List<Map<String, Object?>> rows = <Map<String, Object?>>[];
      for (final Object? entry in listRaw) {
        if (entry is! Map<String, dynamic>) {
          throw MealMatrixDbException(
            DbErrorCode.corruptedBackup,
            'Backup table "$table" contains a corrupted row.',
          );
        }
        rows.add(Map<String, Object?>.from(entry));
      }
      parsed[table] = rows;
      counts[table] = rows.length;
    }

    return BackupValidationResult(
      schemaVersion: versionRaw,
      exportedAtUtc: decoded['exported_at_utc'] as String? ?? '',
      tableRowCounts: counts,
      tables: parsed,
    );
  }

  Future<BackupValidationResult> importFromJson(
    String rawJson, {
    required bool confirmOverwrite,
  }) async {
    if (!confirmOverwrite) {
      throw const MealMatrixDbException(
        DbErrorCode.overwriteNotConfirmed,
        'Existing data was preserved. Confirm overwrite before importing.',
      );
    }
    final BackupValidationResult validated = validateBackupJson(rawJson);
    await _driver.replaceAllTables(
      validated.tables,
      schemaVersion: validated.schemaVersion,
    );
    return validated;
  }
}
