import 'dart:convert';
import 'dart:math';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Persisted leftover tracking record (honestly never determines food safety
/// automatically — always reminds users to verify storage & smell/appearance).
class LeftoverItem {
  const LeftoverItem({
    required this.id,
    required this.familyId,
    required this.dishName,
    required this.quantityLabel,
    required this.preparedDateIso,
    required this.storageLocation,
    this.useByDateIso,
    this.status = 'available', // available | used | discarded
    this.notes,
  });

  final String id;
  final String familyId;
  final String dishName;
  final String quantityLabel;
  final String preparedDateIso;
  final String storageLocation;
  final String? useByDateIso;
  final String status;
  final String? notes;

  bool isApproachingOrPastUseBy(DateTime now) {
    if (status != 'available' || useByDateIso == null) return false;
    final DateTime? target = DateTime.tryParse(useByDateIso!);
    if (target == null) return false;
    final DateTime today = DateTime(now.year, now.month, now.day);
    return target.difference(today).inDays <= 1;
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'dish_name': dishName,
        'quantity_label': quantityLabel,
        'prepared_date': preparedDateIso,
        'storage_location': storageLocation,
        'use_by_date': useByDateIso,
        'status': status,
        'notes': notes,
      };

  factory LeftoverItem.fromJson(Map<String, dynamic> json) => LeftoverItem(
        id: json['id'] as String,
        familyId: json['family_id'] as String,
        dishName: json['dish_name'] as String,
        quantityLabel: json['quantity_label'] as String,
        preparedDateIso: json['prepared_date'] as String,
        storageLocation: json['storage_location'] as String,
        useByDateIso: json['use_by_date'] as String?,
        status: json['status'] as String? ?? 'available',
        notes: json['notes'] as String?,
      );
}

/// Real leftover & waste metrics (no fabricated savings or environmental stats).
class WasteSummary {
  const WasteSummary({
    required this.totalRecords,
    required this.availableCount,
    required this.usedCount,
    required this.discardedCount,
    required this.expiringSoonCount,
  });

  final int totalRecords;
  final int availableCount;
  final int usedCount;
  final int discardedCount;
  final int expiringSoonCount;
}

class LeftoverService {
  LeftoverService(
    this._db, {
    DateTime Function()? clock,
    Random? random,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const String _key = 'mealmatrix_leftovers_v1';
  static const String foodSafetyReminder =
      'MealMatrix cannot determine food safety automatically. Always verify '
      'storage temperature, smell and freshness before consuming leftovers.';

  final MealMatrixDatabaseService _db;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId() {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return 'lft-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<List<LeftoverItem>> _loadAll() async {
    final AppSetting? raw = await _db.settings.getById(_key);
    if (raw == null || raw.value.isEmpty) return <LeftoverItem>[];
    final Object? decoded = jsonDecode(raw.value);
    if (decoded is! List) return <LeftoverItem>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(LeftoverItem.fromJson)
        .toList(growable: true);
  }

  Future<void> _saveAll(List<LeftoverItem> list) async {
    final String now = _nowIso();
    final String encoded =
        jsonEncode(list.map((e) => e.toJson()).toList(growable: false));
    final AppSetting? existing = await _db.settings.getById(_key);
    if (existing == null) {
      await _db.settings.create(
        AppSetting(id: _key, value: encoded, createdAtIso: now, updatedAtIso: now),
      );
    } else {
      await _db.settings.update(
        AppSetting(
          id: _key,
          value: encoded,
          createdAtIso: existing.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
  }

  Future<List<LeftoverItem>> listForFamily(String familyId) async {
    final List<LeftoverItem> all = await _loadAll();
    return all.where((i) => i.familyId == familyId).toList(growable: false);
  }

  Future<LeftoverItem> addLeftover({
    required String familyId,
    required String dishName,
    required String quantityLabel,
    required String preparedDateIso,
    required String storageLocation,
    String? useByDateIso,
    String? notes,
  }) async {
    final List<LeftoverItem> all = await _loadAll();
    final LeftoverItem item = LeftoverItem(
      id: _newId(),
      familyId: familyId,
      dishName: sanitizeText(dishName),
      quantityLabel: sanitizeText(quantityLabel),
      preparedDateIso: preparedDateIso,
      storageLocation: sanitizeText(storageLocation),
      useByDateIso: useByDateIso,
      notes: notes == null ? null : sanitizeText(notes),
    );
    all.add(item);
    await _saveAll(all);
    return item;
  }

  Future<void> updateStatus(String id, String status) async {
    final List<LeftoverItem> all = await _loadAll();
    final int idx = all.indexWhere((i) => i.id == id);
    if (idx == -1) return;
    final LeftoverItem cur = all[idx];
    all[idx] = LeftoverItem(
      id: cur.id,
      familyId: cur.familyId,
      dishName: cur.dishName,
      quantityLabel: cur.quantityLabel,
      preparedDateIso: cur.preparedDateIso,
      storageLocation: cur.storageLocation,
      useByDateIso: cur.useByDateIso,
      status: status,
      notes: cur.notes,
    );
    await _saveAll(all);
  }

  Future<void> deleteLeftover(String id) async {
    final List<LeftoverItem> all = await _loadAll();
    all.removeWhere((i) => i.id == id);
    await _saveAll(all);
  }

  Future<WasteSummary> summarize(String familyId) async {
    final List<LeftoverItem> list = await listForFamily(familyId);
    final DateTime now = _clock();
    return WasteSummary(
      totalRecords: list.length,
      availableCount: list.where((i) => i.status == 'available').length,
      usedCount: list.where((i) => i.status == 'used').length,
      discardedCount: list.where((i) => i.status == 'discarded').length,
      expiringSoonCount:
          list.where((i) => i.isApproachingOrPastUseBy(now)).length,
    );
  }
}
