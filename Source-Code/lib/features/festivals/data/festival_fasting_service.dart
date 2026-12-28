import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Common Indian festivals with configurable default dates (editable by user).
class FestivalPreset {
  const FestivalPreset({
    required this.nameEn,
    required this.nameTa,
    required this.suggestedMonth,
    required this.suggestedDay,
    required this.cuisine,
    required this.notes,
  });

  final String nameEn;
  final String nameTa;
  final int suggestedMonth;
  final int suggestedDay;
  final String cuisine;
  final String notes;

  static const List<FestivalPreset> defaults = <FestivalPreset>[
    FestivalPreset(
      nameEn: 'Pongal',
      nameTa: 'பொங்கல்',
      suggestedMonth: 1,
      suggestedDay: 14,
      cuisine: 'Traditional Tamil',
      notes: 'Harvest festival; dates vary slightly by year.',
    ),
    FestivalPreset(
      nameEn: 'Tamil New Year',
      nameTa: 'தமிழ் புத்தாண்டு',
      suggestedMonth: 4,
      suggestedDay: 14,
      cuisine: 'Traditional Tamil',
      notes: 'Traditional celebratory meal with sweet, sour and bitter notes.',
    ),
    FestivalPreset(
      nameEn: 'Vinayagar Chaturthi',
      nameTa: 'விநாயகர் சதுர்த்தி',
      suggestedMonth: 9,
      suggestedDay: 14,
      cuisine: 'South Indian',
      notes: 'Lunar calendar date — adjust for the current year.',
    ),
    FestivalPreset(
      nameEn: 'Navaratri',
      nameTa: 'நவராத்திரி',
      suggestedMonth: 10,
      suggestedDay: 11,
      cuisine: 'South Indian',
      notes: 'Nine-night festival; dates follow lunar calendar.',
    ),
    FestivalPreset(
      nameEn: 'Deepavali',
      nameTa: 'தீபாவளி',
      suggestedMonth: 11,
      suggestedDay: 8,
      cuisine: 'Festival Special',
      notes: 'Festival of lights; lunar date changes annually.',
    ),
    FestivalPreset(
      nameEn: 'Christmas',
      nameTa: 'கிறிஸ்துமஸ்',
      suggestedMonth: 12,
      suggestedDay: 25,
      cuisine: 'Continental',
      notes: 'Family celebration menu.',
    ),
    FestivalPreset(
      nameEn: 'Eid',
      nameTa: 'ஈத்',
      suggestedMonth: 3,
      suggestedDay: 20,
      cuisine: 'Festival Special',
      notes: 'Lunar date — update to match local sighting.',
    ),
  ];
}

/// Manages configurable Indian festivals and custom household fasting rules.
class FestivalFastingService {
  FestivalFastingService(
    this._db, {
    DateTime Function()? clock,
    Random? random,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  final MealMatrixDatabaseService _db;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  /// Idempotently seeds common Indian festivals for a family (dates editable).
  Future<void> seedDefaultFestivalsIfEmpty({
    required String familyId,
    int? year,
  }) async {
    final List<Festival> existing =
        await _db.festivals.findByField('family_id', familyId);
    if (existing.isNotEmpty) return;

    final int targetYear = year ?? _clock().year;
    final String now = _nowIso();
    for (final FestivalPreset preset in FestivalPreset.defaults) {
      final String m = preset.suggestedMonth.toString().padLeft(2, '0');
      final String d = preset.suggestedDay.toString().padLeft(2, '0');
      await _db.festivals.create(
        Festival(
          id: _newId('fst'),
          familyId: familyId,
          nameEn: preset.nameEn,
          nameTa: preset.nameTa,
          eventDate: '$targetYear-$m-$d',
          isRecurringYearly: true,
          preferredCuisine: preset.cuisine,
          notes: preset.notes,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      );
    }
  }

  Future<List<Festival>> listFestivals(String familyId) async {
    final List<Festival> list = await _db.festivals.list(
      query: DatabaseQuery(
        equals: <String, Object?>{'family_id': familyId},
        sortBy: 'event_date',
      ),
    );
    return list;
  }

  Future<Festival> saveFestival({
    String? existingId,
    required String familyId,
    required String nameEn,
    String? nameTa,
    required String eventDateIso,
    bool isRecurringYearly = true,
    String? preferredCuisine,
    String? notes,
  }) async {
    final String now = _nowIso();
    if (existingId != null) {
      final Festival? current = await _db.festivals.getById(existingId);
      if (current == null) {
        throw const MealMatrixDbException(
          DbErrorCode.notFound,
          'Festival not found.',
        );
      }
      return _db.festivals.update(
        Festival(
          id: current.id,
          familyId: current.familyId,
          nameEn: nameEn,
          nameTa: nameTa,
          eventDate: eventDateIso,
          isRecurringYearly: isRecurringYearly,
          preferredCuisine: preferredCuisine,
          notes: notes,
          createdAtIso: current.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
    return _db.festivals.create(
      Festival(
        id: _newId('fst'),
        familyId: familyId,
        nameEn: nameEn,
        nameTa: nameTa,
        eventDate: eventDateIso,
        isRecurringYearly: isRecurringYearly,
        preferredCuisine: preferredCuisine,
        notes: notes,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<bool> deleteFestival(String id) => _db.festivals.delete(id);

  Future<List<FastingDay>> listFastingDays(String familyId) {
    return _db.fastingDays.list(
      query: DatabaseQuery(
        equals: <String, Object?>{'family_id': familyId},
        sortBy: 'fast_date',
      ),
    );
  }

  Future<FastingDay> saveFastingDay({
    String? existingId,
    required String familyId,
    String? memberId,
    required String fastDateIso,
    String recurrence = 'none',
    required String ruleType, // no_onion_garlic | sattvic | fruit_only | light_veg
    String? notes,
  }) async {
    final String now = _nowIso();
    if (existingId != null) {
      final FastingDay? current = await _db.fastingDays.getById(existingId);
      if (current == null) {
        throw const MealMatrixDbException(
          DbErrorCode.notFound,
          'Fasting record not found.',
        );
      }
      return _db.fastingDays.update(
        FastingDay(
          id: current.id,
          familyId: current.familyId,
          memberId: memberId,
          fastDate: fastDateIso,
          recurrence: recurrence,
          ruleType: ruleType,
          notes: notes,
          createdAtIso: current.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
    return _db.fastingDays.create(
      FastingDay(
        id: _newId('fdy'),
        familyId: familyId,
        memberId: memberId,
        fastDate: fastDateIso,
        recurrence: recurrence,
        ruleType: ruleType,
        notes: notes,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<bool> deleteFastingDay(String id) => _db.fastingDays.delete(id);

  /// Maps configured festivals & fasting days onto the 7-day planner index
  /// (`0 = Mon .. 6 = Sun`) for consumption by [RuleBasedMealGenerator].
  Future<Map<int, String>> resolveDayTypesForWeek({
    required String familyId,
    required String weekStartIso,
  }) async {
    final DateTime start = DateTime.parse(weekStartIso);
    final List<Festival> festivals = await listFestivals(familyId);
    final List<FastingDay> fasts = await listFastingDays(familyId);

    final Map<int, String> dayTypes = <int, String>{};
    for (int i = 0; i < 7; i++) {
      final DateTime day = start.add(Duration(days: i));
      final String iso =
          '${day.year.toString().padLeft(4, '0')}-'
          '${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}';

      final bool isFast = fasts.any((f) => f.fastDate == iso);
      final bool isFest = festivals.any((f) => f.eventDate == iso);
      // Fasting restrictions take precedence over festival suggestions if both fall on same day.
      if (isFast) {
        dayTypes[i] = 'fasting';
      } else if (isFest) {
        dayTypes[i] = 'festival';
      } else {
        dayTypes[i] = 'regular';
      }
    }
    return dayTypes;
  }

  /// Excludes recipes containing ingredients prohibited by custom fasting notes
  /// (for example `excluded: onion, garlic`) — allergy checks still run separately
  /// with higher priority.
  bool passesFastingExclusions({
    required Recipe recipe,
    required List<Ingredient> ingredients,
    required List<String> excludedKeywords,
  }) {
    final List<String> needles = excludedKeywords
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (needles.isEmpty) return true;

    final String titleLower = recipe.titleEn.toLowerCase();
    for (final String needle in needles) {
      if (titleLower.contains(needle)) return false;
      if (ingredients.any((i) => i.nameEn.toLowerCase().contains(needle))) {
        return false;
      }
    }
    return true;
  }
}
