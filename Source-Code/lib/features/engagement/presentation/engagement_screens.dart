import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';
import '../../../core/widgets/widgets.dart';
import '../data/notification_center_service.dart';

/// Displays bookmarked favorite recipes for the active family.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    super.key,
    required this.familyId,
    required this.db,
    this.onOpenRecipe,
  });

  final String familyId;
  final MealMatrixDatabaseService db;
  final ValueChanged<Recipe>? onOpenRecipe;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final TextEditingController _search = TextEditingController();
  List<(Favorite, Recipe)> _entries = const <(Favorite, Recipe)>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Favorite> favs =
        await widget.db.favorites.findByField('family_id', widget.familyId);
    final List<(Favorite, Recipe)> loaded = <(Favorite, Recipe)>[];
    for (final Favorite f in favs) {
      final Recipe? r = await widget.db.recipes.getById(f.recipeId);
      if (r != null) loaded.add((f, r));
    }
    if (!mounted) return;
    setState(() {
      _entries = loaded;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _search.text.trim().toLowerCase();
    final List<(Favorite, Recipe)> filtered = _entries
        .where((e) => q.isEmpty || e.$2.titleEn.toLowerCase().contains(q))
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: MmResponsiveContainer(
        child: Column(
          children: [
            MmSearchBar(
              controller: _search,
              hintText: 'Search favorite recipes...',
              onChanged: (_) => setState(() {}),
              onClear: () => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: _loading
                  ? const MmLoadingState()
                  : filtered.isEmpty
                      ? const MmEmptyState(
                          icon: Icons.favorite_border_rounded,
                          title: 'No Favorites Yet',
                          message:
                              'Bookmark recipes from the Recipe Library to '
                              'find them quickly here.',
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (ctx, i) {
                            final (fav, recipe) = filtered[i];
                            return MmRecipeCard(
                              title: recipe.titleEn,
                              subtitle: '${recipe.cuisine} • ${recipe.dietType}',
                              isFavorite: true,
                              onFavoriteToggle: () async {
                                await widget.db.favorites.delete(fav.id);
                                _load();
                              },
                              onTap: () => widget.onOpenRecipe?.call(recipe),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays completed meal history used for anti-repeat variety scoring.
class MealHistoryScreen extends StatefulWidget {
  const MealHistoryScreen({
    super.key,
    required this.familyId,
    required this.db,
  });

  final String familyId;
  final MealMatrixDatabaseService db;

  @override
  State<MealHistoryScreen> createState() => _MealHistoryScreenState();
}

class _MealHistoryScreenState extends State<MealHistoryScreen> {
  String? _slotFilter;
  List<(MealHistory, String)> _items = const <(MealHistory, String)>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<MealHistory> history =
        await widget.db.mealHistory.findByField('family_id', widget.familyId);
    final List<(MealHistory, String)> joined = <(MealHistory, String)>[];
    for (final MealHistory h in history) {
      final Recipe? r = await widget.db.recipes.getById(h.recipeId);
      joined.add((h, r?.titleEn ?? 'Deleted recipe'));
    }
    if (!mounted) return;
    setState(() {
      _items = joined;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<(MealHistory, String)> visible = _items
        .where((e) => _slotFilter == null || e.$1.mealSlot == _slotFilter)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Meal History')),
      body: MmResponsiveContainer(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _slotFilter == null,
                      onSelected: (_) => setState(() => _slotFilter = null),
                    ),
                  ),
                  for (final String slot in const <String>[
                    'breakfast',
                    'lunch',
                    'dinner',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(slot[0].toUpperCase() + slot.substring(1)),
                        selected: _slotFilter == slot,
                        onSelected: (_) => setState(() => _slotFilter = slot),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: _loading
                  ? const MmLoadingState()
                  : visible.isEmpty
                      ? const MmEmptyState(
                          icon: Icons.history_rounded,
                          title: 'No Meal History Yet',
                          message:
                              'Meals marked completed in the planner or '
                              'cooking assistant appear here.',
                        )
                      : ListView.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (ctx, i) {
                            final (h, title) = visible[i];
                            return Card(
                              child: ListTile(
                                title: Text(title),
                                subtitle: Text(
                                  '${h.cookedDate} • ${h.mealSlot.toUpperCase()} • '
                                  '${h.servingsCooked} servings',
                                ),
                                trailing: h.rating != null
                                    ? Text('★ ${h.rating}')
                                    : null,
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Notification Centre + per-category settings (in-app local reminders).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.service});

  final NotificationCenterService service;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Map<ReminderCategory, bool> _prefs = const <ReminderCategory, bool>{};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final Map<ReminderCategory, bool> p =
        await widget.service.loadPreferences();
    if (!mounted) return;
    setState(() {
      _prefs = p;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<AppReminder> reminders = widget.service.listActive();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _loading
          ? const MmLoadingState()
          : MmResponsiveContainer(
              maxWidth: 720,
              child: ListView(
                children: [
                  const Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Text(
                        'In-app reminder center active. OS background '
                        'notifications require installing '
                        'flutter_local_notifications and granting runtime '
                        'permission on Android.',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const MmSectionHeading(title: 'Active Reminders'),
                  const SizedBox(height: AppSpacing.xs),
                  if (reminders.isEmpty)
                    const MmEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'All Caught Up',
                      message: 'No active reminders right now.',
                    )
                  else
                    ...reminders.map(
                      (r) => Card(
                        child: ListTile(
                          title: Text(r.title),
                          subtitle: Text(r.body),
                          trailing: IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              widget.service.dismiss(r.dedupeKey);
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  const MmSectionHeading(title: 'Reminder Categories'),
                  ...ReminderCategory.values.map(
                    (cat) => SwitchListTile(
                      title: Text(cat.name),
                      value: _prefs[cat] ?? true,
                      onChanged: (v) async {
                        await widget.service.setCategoryEnabled(cat, v);
                        _load();
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
