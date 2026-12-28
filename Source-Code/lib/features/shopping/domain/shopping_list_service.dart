import 'dart:convert';
import 'dart:math';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Persisted pantry stock item used to subtract ingredients already at home.
class PantryEntry {
  const PantryEntry({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  final String name;
  final double quantity;
  final String unit;

  Map<String, Object> toJson() => <String, Object>{
        'name': name,
        'quantity': quantity,
        'unit': unit,
      };

  factory PantryEntry.fromJson(Map<String, dynamic> json) => PantryEntry(
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] as String,
      );
}

/// Normalizes reliably compatible units (`g↔kg`, `ml↔l`) while keeping
/// incompatible units distinct so quantities are never mis-added.
abstract final class UnitNormalizer {
  static ({double quantity, String unit}) normalize(double qty, String rawUnit) {
    final String u = rawUnit.trim().toLowerCase();
    if (u == 'kg' || u == 'kilogram' || u == 'kilograms') {
      return (quantity: qty * 1000.0, unit: 'g');
    }
    if (u == 'g' || u == 'gm' || u == 'gram' || u == 'grams') {
      return (quantity: qty, unit: 'g');
    }
    if (u == 'l' || u == 'litre' || u == 'liter' || u == 'litres' || u == 'liters') {
      return (quantity: qty * 1000.0, unit: 'ml');
    }
    if (u == 'ml' || u == 'millilitre' || u == 'milliliter') {
      return (quantity: qty, unit: 'ml');
    }
    return (quantity: qty, unit: u);
  }

  /// Presents large metric totals cleanly (`1500 g` -> `1.5 kg`).
  static ({double quantity, String unit}) prettify(double qty, String unit) {
    if (unit == 'g' && qty >= 1000) {
      return (quantity: ((qty / 1000) * 100).round() / 100.0, unit: 'kg');
    }
    if (unit == 'ml' && qty >= 1000) {
      return (quantity: ((qty / 1000) * 100).round() / 100.0, unit: 'l');
    }
    return (quantity: (qty * 100).round() / 100.0, unit: unit);
  }
}

/// Generates & manages combined weekly shopping lists from real meal plans.
class ShoppingListService {
  ShoppingListService(
    this._db, {
    DateTime Function()? clock,
    Random? random,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const String _pantrySettingKey = 'mealmatrix_pantry_items_v1';

  final MealMatrixDatabaseService _db;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<List<PantryEntry>> loadPantry() async {
    final AppSetting? setting = await _db.settings.getById(_pantrySettingKey);
    if (setting == null || setting.value.isEmpty) return <PantryEntry>[];
    final Object? decoded = jsonDecode(setting.value);
    if (decoded is! List) return <PantryEntry>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(PantryEntry.fromJson)
        .toList(growable: false);
  }

  Future<void> savePantry(List<PantryEntry> items) async {
    final String now = _nowIso();
    final String encoded =
        jsonEncode(items.map((i) => i.toJson()).toList(growable: false));
    final AppSetting? existing = await _db.settings.getById(_pantrySettingKey);
    if (existing == null) {
      await _db.settings.create(
        AppSetting(
          id: _pantrySettingKey,
          value: encoded,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      );
    } else {
      await _db.settings.update(
        AppSetting(
          id: _pantrySettingKey,
          value: encoded,
          createdAtIso: existing.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
  }

  /// Regenerates a combined weekly shopping list from all planned meals while
  /// preserving manual entries and purchased status of matching items.
  Future<List<ShoppingItem>> generateForWeeklyPlan(String weeklyPlanId) async {
    final List<Meal> meals =
        await _db.meals.findByField('weekly_plan_id', weeklyPlanId);
    final List<ShoppingItem> existing =
        await _db.shoppingItems.findByField('weekly_plan_id', weeklyPlanId);
    final List<PantryEntry> pantry = await loadPantry();

    final Map<String, bool> previouslyCheckedByKey = <String, bool>{};
    final List<ShoppingItem> manualToPreserve = <ShoppingItem>[];
    for (final ShoppingItem item in existing) {
      if (item.isCustom) {
        manualToPreserve.add(item);
      } else {
        final norm = UnitNormalizer.normalize(item.quantity, item.unit);
        previouslyCheckedByKey['${item.name.toLowerCase()}|${norm.unit}'] =
            item.isChecked;
      }
    }

    // Index compatible pantry totals by `(lowerName|normalizedUnit)`.
    final Map<String, double> pantryTotals = <String, double>{};
    for (final PantryEntry entry in pantry) {
      final norm = UnitNormalizer.normalize(entry.quantity, entry.unit);
      final String key = '${entry.name.trim().toLowerCase()}|${norm.unit}';
      pantryTotals[key] = (pantryTotals[key] ?? 0) + norm.quantity;
    }

    // Aggregate recipe ingredients scaled by planned meal servings.
    final Map<
        String,
        ({
          String name,
          String? ingredientId,
          String category,
          String unit,
          double qty,
          int estCostMinor,
        })> combined = {};

    for (final Meal meal in meals) {
      final Recipe? recipe = await _db.recipes.getById(meal.recipeId);
      if (recipe == null) continue;
      final double scale =
          meal.servings / (recipe.servings > 0 ? recipe.servings : 1);
      final List<RecipeIngredient> links =
          await _db.recipeIngredients.findByField('recipe_id', recipe.id);

      for (final RecipeIngredient link in links) {
        final Ingredient? ing = await _db.ingredients.getById(link.ingredientId);
        if (ing == null) continue;
        final norm = UnitNormalizer.normalize(link.quantity * scale, link.unit);
        final String key = '${ing.nameEn.trim().toLowerCase()}|${norm.unit}';

        final int addCost = (ing.unitCostMinor * norm.quantity).round();
        final existingAgg = combined[key];
        if (existingAgg == null) {
          combined[key] = (
            name: ing.nameEn,
            ingredientId: ing.id,
            category: ing.category,
            unit: norm.unit,
            qty: norm.quantity,
            estCostMinor: addCost,
          );
        } else {
          combined[key] = (
            name: existingAgg.name,
            ingredientId: existingAgg.ingredientId,
            category: existingAgg.category,
            unit: existingAgg.unit,
            qty: existingAgg.qty + norm.quantity,
            estCostMinor: existingAgg.estCostMinor + addCost,
          );
        }
      }
    }

    final String now = _nowIso();
    return _db.driver.runTransaction<List<ShoppingItem>>((_) async {
      for (final ShoppingItem old in existing) {
        if (!old.isCustom) {
          await _db.shoppingItems.delete(old.id);
        }
      }

      final List<ShoppingItem> generated = <ShoppingItem>[...manualToPreserve];
      for (final entry in combined.entries) {
        final double available = pantryTotals[entry.key] ?? 0;
        final double needed = entry.value.qty - available;
        if (needed <= 0.001) continue; // Covered entirely by pantry.

        final pretty = UnitNormalizer.prettify(needed, entry.value.unit);
        final ShoppingItem item = await _db.shoppingItems.create(
          ShoppingItem(
            id: _newId('shp'),
            weeklyPlanId: weeklyPlanId,
            ingredientId: entry.value.ingredientId,
            name: entry.value.name,
            quantity: pretty.quantity,
            unit: pretty.unit,
            category: entry.value.category,
            estimatedCostMinor: entry.value.estCostMinor,
            isChecked: previouslyCheckedByKey[entry.key] ?? false,
            isCustom: false,
            createdAtIso: now,
            updatedAtIso: now,
          ),
        );
        generated.add(item);
      }
      return generated;
    });
  }

  Future<ShoppingItem> addManualItem({
    required String weeklyPlanId,
    required String name,
    required double quantity,
    required String unit,
    required String category,
    int estimatedCostMinor = 0,
  }) async {
    final String now = _nowIso();
    return _db.shoppingItems.create(
      ShoppingItem(
        id: _newId('shp'),
        weeklyPlanId: weeklyPlanId,
        name: name,
        quantity: quantity,
        unit: unit,
        category: category,
        estimatedCostMinor: estimatedCostMinor,
        isCustom: true,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<ShoppingItem> togglePurchased(ShoppingItem item, bool checked) {
    return _db.shoppingItems.update(
      ShoppingItem(
        id: item.id,
        weeklyPlanId: item.weeklyPlanId,
        ingredientId: item.ingredientId,
        name: item.name,
        quantity: item.quantity,
        unit: item.unit,
        category: item.category,
        estimatedCostMinor: item.estimatedCostMinor,
        actualCostMinor: item.actualCostMinor,
        isChecked: checked,
        isCustom: item.isCustom,
        wastedQuantity: item.wastedQuantity,
        wasteReason: item.wasteReason,
        createdAtIso: item.createdAtIso,
        updatedAtIso: _nowIso(),
      ),
    );
  }

  Future<bool> deleteItem(String id) => _db.shoppingItems.delete(id);
}
