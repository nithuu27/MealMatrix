import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/domain/dashboard_summary.dart';
import '../domain/shopping_list_service.dart';

/// Combined weekly shopping list grouped by category with pantry subtraction,
/// progress indicator, manual entries & non-destructive regeneration.
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({
    super.key,
    required this.weeklyPlanId,
    required this.db,
    required this.service,
    this.currencyCode = 'INR',
    this.onChanged,
  });

  final String weeklyPlanId;
  final MealMatrixDatabaseService db;
  final ShoppingListService service;
  final String currencyCode;
  final VoidCallback? onChanged;

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<ShoppingItem> _items = const <ShoppingItem>[];
  String? _selectedCategory;
  bool _loading = true;
  bool _regenerating = false;

  static const List<String> _categories = <String>[
    'produce',
    'fruits',
    'grains',
    'dairy',
    'protein',
    'spices',
    'oils',
    'pantry',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<ShoppingItem> list =
        await widget.db.getShoppingListForPlan(widget.weeklyPlanId);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _regenerate() async {
    setState(() => _regenerating = true);
    await widget.service.generateForWeeklyPlan(widget.weeklyPlanId);
    await _load();
    widget.onChanged?.call();
    if (!mounted) return;
    setState(() => _regenerating = false);
    MmFeedback.showSuccess(
      context,
      'Shopping list updated. Manual & purchased items were preserved.',
    );
  }

  Future<void> _addItemSheet() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController qtyCtrl = TextEditingController(text: '1');
    final TextEditingController unitCtrl = TextEditingController(text: 'pcs');
    final TextEditingController costCtrl = TextEditingController();
    String category = 'pantry';

    await showMmBottomSheet<void>(
      context: context,
      title: 'Add Shopping Item',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MmTextField(label: 'Item Name', controller: nameCtrl),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: MmTextField(
                    label: 'Quantity',
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: MmTextField(label: 'Unit', controller: unitCtrl),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: _categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c[0].toUpperCase() + c.substring(1)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (v) {
                if (v != null) setSheetState(() => category = v);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            MmTextField(
              label: 'Estimated Price (optional)',
              controller: costCtrl,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.md),
            MmPrimaryButton(
              label: 'Add Item',
              onPressed: () async {
                final double? qty = double.tryParse(qtyCtrl.text.trim());
                if (nameCtrl.text.trim().isEmpty || qty == null || qty <= 0) {
                  return;
                }
                final double est = double.tryParse(costCtrl.text.trim()) ?? 0;
                await widget.service.addManualItem(
                  weeklyPlanId: widget.weeklyPlanId,
                  name: nameCtrl.text,
                  quantity: qty,
                  unit: unitCtrl.text.trim().isEmpty ? 'pcs' : unitCtrl.text.trim(),
                  category: category,
                  estimatedCostMinor: (est * 100).round(),
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                await _load();
                widget.onChanged?.call();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = _searchController.text.trim().toLowerCase();
    final List<ShoppingItem> visible = _items.where((i) {
      if (_selectedCategory != null && i.category != _selectedCategory) {
        return false;
      }
      if (query.isNotEmpty && !i.name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList(growable: false);

    final int purchased = _items.where((i) => i.isChecked).length;
    final double ratio = _items.isEmpty ? 0 : purchased / _items.length;
    final int estTotal = _items.fold<int>(0, (s, i) => s + i.estimatedCostMinor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping List'),
        actions: [
          IconButton(
            tooltip: 'Regenerate from weekly plan',
            onPressed: _regenerating ? null : _regenerate,
            icon: _regenerating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItemSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Progress Card ────────────────────────────────────────────
              Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$purchased / ${_items.length} purchased (${(ratio * 100).round()}%)',
                            style: context.textTheme.titleSmall,
                          ),
                          if (estTotal > 0)
                            Text(
                              'Est. ${DashboardDataLoader.formatMoney(estTotal, widget.currencyCode)}',
                              style: context.textTheme.titleSmall?.copyWith(
                                color: context.mealColors.goldOnSurfaceText,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        borderRadius: AppRadius.borderPill,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              MmSearchBar(
                controller: _searchController,
                hintText: 'Search shopping items...',
                onChanged: (_) => setState(() {}),
                onClear: () => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: _selectedCategory == null,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = null),
                      ),
                    ),
                    ..._categories.map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(c[0].toUpperCase() + c.substring(1)),
                          selected: _selectedCategory == c,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = c),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: _loading
                    ? const MmLoadingState(message: 'Loading shopping list...')
                    : visible.isEmpty
                        ? MmEmptyState(
                            icon: Icons.shopping_bag_outlined,
                            title: 'No Shopping Items',
                            message:
                                'Tap sync to generate items from your weekly '
                                'menu, or add custom items manually.',
                            actionLabel: 'Generate from Plan',
                            onActionTap: _regenerate,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 88),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (ctx, i) {
                              final ShoppingItem item = visible[i];
                              return Dismissible(
                                key: ValueKey<String>(item.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: context.colorScheme.error,
                                    borderRadius: AppRadius.borderMd,
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: context.colorScheme.onError,
                                  ),
                                ),
                                onDismissed: (_) async {
                                  await widget.service.deleteItem(item.id);
                                  await _load();
                                  widget.onChanged?.call();
                                },
                                child: MmShoppingItemTile(
                                  name: item.name,
                                  quantityLabel: '${item.quantity} ${item.unit}',
                                  categoryLabel: item.category,
                                  costLabel: item.estimatedCostMinor > 0
                                      ? DashboardDataLoader.formatMoney(
                                          item.estimatedCostMinor,
                                          widget.currencyCode,
                                        )
                                      : null,
                                  isChecked: item.isChecked,
                                  onChanged: (checked) async {
                                    await widget.service
                                        .togglePurchased(item, checked);
                                    await _load();
                                    widget.onChanged?.call();
                                  },
                                ),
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
