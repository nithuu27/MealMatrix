import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/widgets/widgets.dart';
import '../data/recipe_management_service.dart';
import 'recipe_detail_screen.dart';

/// Searchable, filterable Recipe Library integrating allergy safety badges.
class RecipeLibraryScreen extends StatefulWidget {
  const RecipeLibraryScreen({
    super.key,
    required this.recipeService,
    this.familyId,
    this.onAddRecipe,
    this.onSelectRecipe,
    this.selectionMode = false,
  });

  final RecipeManagementService recipeService;
  final String? familyId;
  final VoidCallback? onAddRecipe;
  final ValueChanged<RecipeDetails>? onSelectRecipe;
  final bool selectionMode;

  @override
  State<RecipeLibraryScreen> createState() => _RecipeLibraryScreenState();
}

class _RecipeLibraryScreenState extends State<RecipeLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedSlot;
  String? _selectedDiet;
  String _sortBy = 'title_en';
  bool _loading = true;
  List<RecipeDetails> _items = const <RecipeDetails>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<Recipe> recipes = await widget.recipeService.browseRecipes(
      searchTerm: _searchController.text,
      mealSlot: _selectedSlot,
      dietType: _selectedDiet,
      sortBy: _sortBy,
    );
    final List<RecipeDetails> hydrated = <RecipeDetails>[];
    for (final Recipe r in recipes) {
      hydrated.add(
        await widget.recipeService.getRecipeDetails(
          r.id,
          familyId: widget.familyId,
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _items = hydrated;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectionMode ? 'Choose Recipe' : 'Recipes'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort recipes',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (value) {
              setState(() => _sortBy = value);
              _load();
            },
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem(value: 'title_en', child: Text('Sort by Name')),
              PopupMenuItem(value: 'prep_minutes', child: Text('Sort by Prep Time')),
              PopupMenuItem(value: 'estimated_cost_minor', child: Text('Sort by Cost')),
            ],
          ),
        ],
      ),
      floatingActionButton: widget.onAddRecipe == null
          ? null
          : FloatingActionButton.extended(
              onPressed: widget.onAddRecipe,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Recipe'),
            ),
      body: SafeArea(
        child: MmResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MmSearchBar(
                controller: _searchController,
                hintText: 'Search recipes or cuisines...',
                onChanged: (_) => _load(),
                onClear: _load,
              ),
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('All Meals'),
                        selected: _selectedSlot == null,
                        onSelected: (_) {
                          setState(() => _selectedSlot = null);
                          _load();
                        },
                      ),
                    ),
                    ...RecipeCategories.mealSlots.map(
                      (slot) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(slot[0].toUpperCase() + slot.substring(1)),
                          selected: _selectedSlot == slot,
                          onSelected: (_) {
                            setState(() => _selectedSlot = slot);
                            _load();
                          },
                        ),
                      ),
                    ),
                    ...RecipeCategories.dietTypes.map(
                      (diet) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(diet),
                          selected: _selectedDiet == diet,
                          onSelected: (selected) {
                            setState(() => _selectedDiet = selected ? diet : null);
                            _load();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: _loading
                    ? const MmLoadingState(message: 'Loading recipes...')
                    : _items.isEmpty
                        ? MmEmptyState(
                            icon: Icons.menu_book_outlined,
                            title: 'No Recipes Found',
                            message:
                                'Add your family recipes or clear active search '
                                'filters.',
                            actionLabel: widget.onAddRecipe != null
                                ? 'Add Recipe'
                                : null,
                            onActionTap: widget.onAddRecipe,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: _items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (context, index) {
                              final RecipeDetails d = _items[index];
                              final bool blocked = d.safety?.isBlocked ?? false;
                              final String? badge = blocked
                                  ? 'ALLERGY WARNING'
                                  : (d.recipe.isFestivalSpecial
                                      ? 'FESTIVAL'
                                      : (d.recipe.isFastingFriendly
                                          ? 'FASTING SAFE'
                                          : null));

                              return MmRecipeCard(
                                title: d.recipe.titleEn,
                                subtitle:
                                    '${d.recipe.cuisine} • ${d.recipe.dietType}',
                                metaPrimary:
                                    '${d.recipe.prepMinutes + d.recipe.cookMinutes} min',
                                metaSecondary: d.recipe.mealSlot.toUpperCase(),
                                badgeLabel: badge,
                                isFavorite: d.isFavorite,
                                onFavoriteToggle: widget.familyId == null
                                    ? null
                                    : () async {
                                        await widget.recipeService.toggleFavorite(
                                          familyId: widget.familyId!,
                                          recipeId: d.recipe.id,
                                        );
                                        _load();
                                      },
                                onTap: () {
                                  if (widget.selectionMode && blocked) {
                                    MmFeedback.showError(
                                      context,
                                      d.safety!.reason,
                                    );
                                    return;
                                  }
                                  if (widget.onSelectRecipe != null) {
                                    widget.onSelectRecipe!(d);
                                    return;
                                  }
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (routeCtx) => RecipeDetailScreen(
                                        recipeId: d.recipe.id,
                                        recipeService: widget.recipeService,
                                        familyId: widget.familyId,
                                        onDeleted: () {
                                          Navigator.of(routeCtx).pop();
                                          _load();
                                        },
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Complete Add / Edit Recipe screen supporting ingredients, steps & nutrition.
class RecipeEditorScreen extends StatefulWidget {
  const RecipeEditorScreen({
    super.key,
    required this.recipeService,
    required this.onSaved,
    this.existing,
  });

  final RecipeManagementService recipeService;
  final RecipeDetails? existing;
  final ValueChanged<RecipeDetails> onSaved;

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _cuisineController;
  late final TextEditingController _prepController;
  late final TextEditingController _cookController;
  late final TextEditingController _servingsController;
  late final TextEditingController _costController;
  late final TextEditingController _caloriesController;
  late final TextEditingController _allergensController;

  late String _mealSlot;
  late String _dietType;
  late bool _isFasting;
  late bool _isFestival;
  late List<RecipeIngredientDraft> _ingredients;
  late List<CookingStepDraft> _steps;

  final TextEditingController _ingNameCtrl = TextEditingController();
  final TextEditingController _ingQtyCtrl = TextEditingController();
  final TextEditingController _ingUnitCtrl = TextEditingController(text: 'g');
  final TextEditingController _stepTextCtrl = TextEditingController();
  final TextEditingController _stepTimerCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final Recipe? r = widget.existing?.recipe;
    _titleController = TextEditingController(text: r?.titleEn ?? '');
    _cuisineController =
        TextEditingController(text: r?.cuisine ?? 'South Indian');
    _prepController = TextEditingController(text: '${r?.prepMinutes ?? 15}');
    _cookController = TextEditingController(text: '${r?.cookMinutes ?? 20}');
    _servingsController = TextEditingController(text: '${r?.servings ?? 4}');
    _costController = TextEditingController(
      text: r == null ? '' : (r.estimatedCostMinor / 100).toString(),
    );
    _caloriesController =
        TextEditingController(text: r == null || r.calories == 0 ? '' : '${r.calories}');
    _allergensController = TextEditingController(text: r?.allergenTags ?? '');
    _mealSlot = r?.mealSlot ?? 'lunch';
    _dietType = r?.dietType ?? 'Vegetarian';
    _isFasting = r?.isFastingFriendly ?? false;
    _isFestival = r?.isFestivalSpecial ?? false;
    _ingredients = (widget.existing?.ingredients ?? const [])
        .map(
          (i) => RecipeIngredientDraft(
            name: i.ingredient.nameEn,
            quantity: i.link.quantity,
            unit: i.link.unit,
            category: i.ingredient.category,
            isOptional: i.link.isOptional,
            allergenTag: i.ingredient.allergenTag,
          ),
        )
        .toList(growable: true);
    _steps = (widget.existing?.steps ?? const [])
        .map(
          (s) => CookingStepDraft(
            instruction: s.instructionEn,
            timerSeconds: s.timerSeconds,
            tip: s.tipEn,
          ),
        )
        .toList(growable: true);
  }

  void _addIngredient() {
    final String name = _ingNameCtrl.text.trim();
    final double? qty = double.tryParse(_ingQtyCtrl.text.trim());
    final String unit = _ingUnitCtrl.text.trim();
    if (name.isEmpty || qty == null || qty <= 0 || unit.isEmpty) return;
    setState(() {
      _ingredients.add(
        RecipeIngredientDraft(name: name, quantity: qty, unit: unit),
      );
      _ingNameCtrl.clear();
      _ingQtyCtrl.clear();
    });
  }

  void _addStep() {
    final String text = _stepTextCtrl.text.trim();
    if (text.isEmpty) return;
    final int mins = int.tryParse(_stepTimerCtrl.text.trim()) ?? 0;
    setState(() {
      _steps.add(CookingStepDraft(instruction: text, timerSeconds: mins * 60));
      _stepTextCtrl.clear();
      _stepTimerCtrl.clear();
    });
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final double costMajor = double.tryParse(_costController.text.trim()) ?? 0;
      final RecipeDetails saved = await widget.recipeService.saveRecipe(
        existingRecipeId: widget.existing?.recipe.id,
        titleEn: _titleController.text,
        mealSlot: _mealSlot,
        dietType: _dietType,
        cuisine: _cuisineController.text.trim().isEmpty
            ? 'South Indian'
            : _cuisineController.text.trim(),
        prepMinutes: int.tryParse(_prepController.text.trim()) ?? 15,
        cookMinutes: int.tryParse(_cookController.text.trim()) ?? 20,
        servings: int.tryParse(_servingsController.text.trim()) ?? 4,
        isFastingFriendly: _isFasting,
        isFestivalSpecial: _isFestival,
        estimatedCostMinor: (costMajor * 100).round(),
        calories: int.tryParse(_caloriesController.text.trim()) ?? 0,
        allergenTags: _allergensController.text,
        ingredients: _ingredients,
        steps: _steps,
      );
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Recipe saved.');
      widget.onSaved(saved);
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _cuisineController.dispose();
    _prepController.dispose();
    _cookController.dispose();
    _servingsController.dispose();
    _costController.dispose();
    _caloriesController.dispose();
    _allergensController.dispose();
    _ingNameCtrl.dispose();
    _ingQtyCtrl.dispose();
    _ingUnitCtrl.dispose();
    _stepTextCtrl.dispose();
    _stepTimerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Add Recipe' : 'Edit Recipe'),
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 680,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MmTextField(
                    label: 'Recipe Name',
                    controller: _titleController,
                    hintText: 'e.g., Idli & Sambar',
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter a recipe name.' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Cuisine / Category',
                    controller: _cuisineController,
                    hintText: 'South Indian, Traditional Tamil, etc.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _mealSlot,
                          decoration:
                              const InputDecoration(labelText: 'Meal Category'),
                          items: RecipeCategories.mealSlots
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s[0].toUpperCase() + s.substring(1)),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (v) {
                            if (v != null) setState(() => _mealSlot = v);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _dietType,
                          decoration:
                              const InputDecoration(labelText: 'Diet Type'),
                          items: RecipeCategories.dietTypes
                              .map(
                                (d) => DropdownMenuItem(value: d, child: Text(d)),
                              )
                              .toList(growable: false),
                          onChanged: (v) {
                            if (v != null) setState(() => _dietType = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: MmTextField(
                          label: 'Prep (min)',
                          controller: _prepController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: MmTextField(
                          label: 'Cook (min)',
                          controller: _cookController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: MmTextField(
                          label: 'Servings',
                          controller: _servingsController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: MmTextField(
                          label: 'Est. Cost (optional)',
                          controller: _costController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: MmTextField(
                          label: 'Calories kcal (optional)',
                          controller: _caloriesController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Known Allergens (comma-separated)',
                    controller: _allergensController,
                    hintText: 'e.g., Peanuts, Dairy, Wheat',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fasting-friendly'),
                    value: _isFasting,
                    onChanged: (v) => setState(() => _isFasting = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Festival special'),
                    value: _isFestival,
                    onChanged: (v) => setState(() => _isFestival = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const MmSectionHeading(title: 'Ingredients'),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: MmTextField(label: 'Item', controller: _ingNameCtrl),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: MmTextField(
                          label: 'Qty',
                          controller: _ingQtyCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: MmTextField(label: 'Unit', controller: _ingUnitCtrl),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addIngredient,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Ingredient'),
                    ),
                  ),
                  if (_ingredients.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _ingredients
                          .map(
                            (i) => InputChip(
                              label: Text('${i.name} • ${i.quantity} ${i.unit}'),
                              onDeleted: () =>
                                  setState(() => _ingredients.remove(i)),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  const MmSectionHeading(title: 'Cooking Steps'),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: MmTextField(
                          label: 'Step instruction',
                          controller: _stepTextCtrl,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 2,
                        child: MmTextField(
                          label: 'Timer (m)',
                          controller: _stepTimerCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addStep,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add Step'),
                    ),
                  ),
                  ..._steps.asMap().entries.map(
                        (e) => ListTile(
                          dense: true,
                          title: Text('${e.key + 1}. ${e.value.instruction}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () =>
                                setState(() => _steps.removeAt(e.key)),
                          ),
                        ),
                      ),
                  const SizedBox(height: AppSpacing.xl),
                  MmPrimaryButton(
                    label: 'Save Recipe',
                    icon: Icons.check_rounded,
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
