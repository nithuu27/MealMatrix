import 'dart:convert';
import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Actual paid expense record — strictly separated from estimated recipe costs.
class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.familyId,
    required this.amountMinor,
    required this.category,
    required this.purchaseDateIso,
    required this.description,
  });

  final String id;
  final String familyId;
  final int amountMinor;
  final String category;
  final String purchaseDateIso;
  final String description;

  Map<String, Object> toJson() => <String, Object>{
        'id': id,
        'family_id': familyId,
        'amount_minor': amountMinor,
        'category': category,
        'purchase_date': purchaseDateIso,
        'description': description,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
        id: json['id'] as String,
        familyId: json['family_id'] as String,
        amountMinor: json['amount_minor'] as int,
        category: json['category'] as String,
        purchaseDateIso: json['purchase_date'] as String,
        description: json['description'] as String,
      );
}

/// Budget status classification driving honest in-app warnings.
enum BudgetAlertLevel { none, approaching, reached, exceeded }

/// Computed budget overview separating estimated cost from actual paid spend.
class BudgetReport {
  const BudgetReport({
    required this.budget,
    required this.actualSpentMinor,
    required this.categoryTotalsMinor,
    required this.expenses,
  });

  final Budget? budget;
  final int actualSpentMinor;
  final Map<String, int> categoryTotalsMinor;
  final List<ExpenseRecord> expenses;

  int get limitMinor => budget?.limitMinor ?? 0;
  int get remainingMinor => limitMinor - actualSpentMinor;

  double get ratio {
    if (budget == null || limitMinor <= 0) return 0;
    return (actualSpentMinor / limitMinor).clamp(0.0, 1.0);
  }

  BudgetAlertLevel get alertLevel {
    if (budget == null || limitMinor <= 0) return BudgetAlertLevel.none;
    if (actualSpentMinor > limitMinor) return BudgetAlertLevel.exceeded;
    if (actualSpentMinor == limitMinor) return BudgetAlertLevel.reached;
    if (actualSpentMinor >= (limitMinor * 0.85)) {
      return BudgetAlertLevel.approaching;
    }
    return BudgetAlertLevel.none;
  }
}

/// Manages weekly/monthly budgets and actual recorded grocery expenses.
class BudgetService {
  BudgetService(
    this._db, {
    DateTime Function()? clock,
    Random? random,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const String _expensesKey = 'mealmatrix_expenses_v1';

  final MealMatrixDatabaseService _db;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<List<ExpenseRecord>> _loadExpenses() async {
    final AppSetting? raw = await _db.settings.getById(_expensesKey);
    if (raw == null || raw.value.isEmpty) return <ExpenseRecord>[];
    final Object? decoded = jsonDecode(raw.value);
    if (decoded is! List) return <ExpenseRecord>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ExpenseRecord.fromJson)
        .toList(growable: true);
  }

  Future<void> _saveExpenses(List<ExpenseRecord> list) async {
    final String now = _nowIso();
    final String encoded =
        jsonEncode(list.map((e) => e.toJson()).toList(growable: false));
    final AppSetting? existing = await _db.settings.getById(_expensesKey);
    if (existing == null) {
      await _db.settings.create(
        AppSetting(
          id: _expensesKey,
          value: encoded,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      );
    } else {
      await _db.settings.update(
        AppSetting(
          id: _expensesKey,
          value: encoded,
          createdAtIso: existing.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
  }

  Future<Budget> setBudget({
    required String familyId,
    required String periodType, // weekly | monthly
    required String periodStartIso,
    required int limitMinor,
    String currencyCode = 'INR',
  }) async {
    if (limitMinor < 0) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Budget limit cannot be negative.',
      );
    }
    final List<Budget> existing = await _db.budgets.list(
      query: DatabaseQuery(
        equals: <String, Object?>{
          'family_id': familyId,
          'period_type': periodType,
          'period_start': periodStartIso,
        },
      ),
    );
    final String now = _nowIso();
    if (existing.isNotEmpty) {
      final Budget b = existing.first;
      return _db.budgets.update(
        Budget(
          id: b.id,
          familyId: familyId,
          periodType: periodType,
          periodStart: periodStartIso,
          limitMinor: limitMinor,
          estimatedSpendMinor: b.estimatedSpendMinor,
          actualSpendMinor: b.actualSpendMinor,
          wasteCostMinor: b.wasteCostMinor,
          currencyCode: currencyCode,
          createdAtIso: b.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
    return _db.budgets.create(
      Budget(
        id: _newId('bdg'),
        familyId: familyId,
        periodType: periodType,
        periodStart: periodStartIso,
        limitMinor: limitMinor,
        currencyCode: currencyCode,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<ExpenseRecord> addExpense({
    required String familyId,
    required int amountMinor,
    required String category,
    required String purchaseDateIso,
    required String description,
  }) async {
    if (amountMinor <= 0) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Expense amount must be greater than zero.',
      );
    }
    final List<ExpenseRecord> all = await _loadExpenses();
    final ExpenseRecord rec = ExpenseRecord(
      id: _newId('exp'),
      familyId: familyId,
      amountMinor: amountMinor,
      category: category,
      purchaseDateIso: purchaseDateIso,
      description: sanitizeText(description),
    );
    all.add(rec);
    await _saveExpenses(all);
    await _syncActualSpendIntoBudget(familyId, purchaseDateIso);
    return rec;
  }

  Future<void> deleteExpense(String familyId, String expenseId) async {
    final List<ExpenseRecord> all = await _loadExpenses();
    all.removeWhere((e) => e.id == expenseId && e.familyId == familyId);
    await _saveExpenses(all);
  }

  Future<void> _syncActualSpendIntoBudget(
    String familyId,
    String purchaseDateIso,
  ) async {
    final String monthPrefix =
        purchaseDateIso.length >= 7 ? purchaseDateIso.substring(0, 7) : purchaseDateIso;
    final List<Budget> budgets = await _db.budgets.list(
      query: DatabaseQuery(
        equals: <String, Object?>{'family_id': familyId, 'period_type': 'monthly'},
      ),
    );
    final List<ExpenseRecord> all = await _loadExpenses();
    final int monthSpend = all
        .where((e) =>
            e.familyId == familyId && e.purchaseDateIso.startsWith(monthPrefix))
        .fold<int>(0, (s, e) => s + e.amountMinor);

    for (final Budget b in budgets) {
      if (b.periodStart.startsWith(monthPrefix)) {
        await _db.budgets.update(
          Budget(
            id: b.id,
            familyId: b.familyId,
            periodType: b.periodType,
            periodStart: b.periodStart,
            limitMinor: b.limitMinor,
            estimatedSpendMinor: b.estimatedSpendMinor,
            actualSpendMinor: monthSpend,
            wasteCostMinor: b.wasteCostMinor,
            currencyCode: b.currencyCode,
            createdAtIso: b.createdAtIso,
            updatedAtIso: _nowIso(),
          ),
        );
      }
    }
  }

  Future<BudgetReport> loadReport({
    required String familyId,
    String periodType = 'monthly',
  }) async {
    final List<Budget> budgets = await _db.budgets.list(
      query: DatabaseQuery(
        equals: <String, Object?>{
          'family_id': familyId,
          'period_type': periodType,
        },
        sortBy: 'period_start',
        descending: true,
        limit: 1,
      ),
    );
    final List<ExpenseRecord> expenses = (await _loadExpenses())
        .where((e) => e.familyId == familyId)
        .toList(growable: false);
    final Map<String, int> byCategory = <String, int>{};
    int totalSpent = 0;
    for (final ExpenseRecord e in expenses) {
      totalSpent += e.amountMinor;
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amountMinor;
    }

    return BudgetReport(
      budget: budgets.isEmpty ? null : budgets.first,
      actualSpentMinor: totalSpent,
      categoryTotalsMinor: byCategory,
      expenses: expenses,
    );
  }
}
