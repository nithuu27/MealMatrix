import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/leftover_service.dart';

/// Food Waste & Leftover Tracking screen reporting real recorded totals only.
class FoodWasteScreen extends StatefulWidget {
  const FoodWasteScreen({
    super.key,
    required this.familyId,
    required this.service,
  });

  final String familyId;
  final LeftoverService service;

  @override
  State<FoodWasteScreen> createState() => _FoodWasteScreenState();
}

class _FoodWasteScreenState extends State<FoodWasteScreen> {
  List<LeftoverItem> _items = const <LeftoverItem>[];
  WasteSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final List<LeftoverItem> list =
        await widget.service.listForFamily(widget.familyId);
    final WasteSummary summary =
        await widget.service.summarize(widget.familyId);
    if (!mounted) return;
    setState(() {
      _items = list;
      _summary = summary;
      _loading = false;
    });
  }

  Future<void> _addSheet() async {
    final TextEditingController dishCtrl = TextEditingController();
    final TextEditingController qtyCtrl = TextEditingController(text: '2 bowls');
    final TextEditingController storageCtrl = TextEditingController(text: 'Fridge');
    final TextEditingController useByCtrl = TextEditingController();

    await showMmBottomSheet<void>(
      context: context,
      title: 'Add Leftover',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MmTextField(label: 'Dish Name', controller: dishCtrl),
          const SizedBox(height: AppSpacing.sm),
          MmTextField(label: 'Quantity', controller: qtyCtrl),
          const SizedBox(height: AppSpacing.sm),
          MmTextField(label: 'Storage Location', controller: storageCtrl),
          const SizedBox(height: AppSpacing.sm),
          MmTextField(
            label: 'Use-By Date (YYYY-MM-DD, optional)',
            controller: useByCtrl,
          ),
          const SizedBox(height: AppSpacing.md),
          MmPrimaryButton(
            label: 'Save Leftover',
            onPressed: () async {
              if (dishCtrl.text.trim().isEmpty) return;
              final DateTime now = DateTime.now();
              final String today =
                  '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
              await widget.service.addLeftover(
                familyId: widget.familyId,
                dishName: dishCtrl.text,
                quantityLabel: qtyCtrl.text,
                preparedDateIso: today,
                storageLocation: storageCtrl.text,
                useByDateIso: useByCtrl.text.trim().isEmpty
                    ? null
                    : useByCtrl.text.trim(),
              );
              if (!mounted) return;
              Navigator.of(context).pop();
              _load();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final WasteSummary? s = _summary;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Food Waste & Leftovers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Leftover'),
      ),
      body: _loading || s == null
          ? const MmLoadingState(message: 'Loading leftovers...')
          : SafeArea(
              child: MmResponsiveContainer(
                maxWidth: 760,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 88),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: AppSpacing.cardPadding,
                        decoration: BoxDecoration(
                          color: colors.aubergineSurface,
                          borderRadius: AppRadius.borderMd,
                        ),
                        child: Text(
                          LeftoverService.foodSafetyReminder,
                          style: context.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          SizedBox(
                            width: 165,
                            child: MmDashboardCard(
                              title: 'Available',
                              value: '${s.availableCount}',
                              icon: Icons.kitchen_outlined,
                            ),
                          ),
                          SizedBox(
                            width: 165,
                            child: MmDashboardCard(
                              title: 'Used',
                              value: '${s.usedCount}',
                              icon: Icons.check_circle_outline_rounded,
                            ),
                          ),
                          SizedBox(
                            width: 165,
                            child: MmDashboardCard(
                              title: 'Discarded',
                              value: '${s.discardedCount}',
                              icon: Icons.delete_outline_rounded,
                            ),
                          ),
                          SizedBox(
                            width: 165,
                            child: MmDashboardCard(
                              title: 'Expiring Soon',
                              value: '${s.expiringSoonCount}',
                              icon: Icons.schedule_rounded,
                              variant: s.expiringSoonCount > 0
                                  ? MmCardVariant.tonal
                                  : MmCardVariant.standard,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const MmSectionHeading(title: 'Tracked Leftovers'),
                      const SizedBox(height: AppSpacing.xs),
                      if (_items.isEmpty)
                        const MmEmptyState(
                          icon: Icons.eco_outlined,
                          title: 'No Leftovers Logged',
                          message: 'Record cooked leftovers to reuse them safely and reduce waste.',
                        )
                      else
                        ..._items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                            child: Card(
                              child: ListTile(
                                title: Text(item.dishName),
                                subtitle: Text(
                                  '${item.quantityLabel} • ${item.storageLocation} • '
                                  '${item.status.toUpperCase()}'
                                  '${item.useByDateIso != null ? " • Use by ${item.useByDateIso}" : ""}',
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) async {
                                    if (v == 'delete') {
                                      await widget.service.deleteLeftover(item.id);
                                    } else {
                                      await widget.service.updateStatus(item.id, v);
                                    }
                                    _load();
                                  },
                                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                                    PopupMenuItem(value: 'used', child: Text('Mark Used')),
                                    PopupMenuItem(value: 'discarded', child: Text('Mark Discarded')),
                                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
