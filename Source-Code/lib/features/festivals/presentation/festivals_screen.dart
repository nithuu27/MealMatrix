import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/festival_fasting_service.dart';

/// Combined Festival & Fasting Management screen with configurable Indian
/// festival dates and custom household fasting rules.
class FestivalsAndFastingScreen extends StatefulWidget {
  const FestivalsAndFastingScreen({
    super.key,
    required this.familyId,
    required this.service,
  });

  final String familyId;
  final FestivalFastingService service;

  @override
  State<FestivalsAndFastingScreen> createState() =>
      _FestivalsAndFastingScreenState();
}

class _FestivalsAndFastingScreenState extends State<FestivalsAndFastingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Festival> _festivals = const <Festival>[];
  List<FastingDay> _fastingDays = const <FastingDay>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await widget.service.seedDefaultFestivalsIfEmpty(familyId: widget.familyId);
    final List<Festival> fests =
        await widget.service.listFestivals(widget.familyId);
    final List<FastingDay> fasts =
        await widget.service.listFastingDays(widget.familyId);
    if (!mounted) return;
    setState(() {
      _festivals = fests;
      _fastingDays = fasts;
      _loading = false;
    });
  }

  Future<void> _addFestivalSheet() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController dateCtrl =
        TextEditingController(text: '2026-01-14');
    final TextEditingController notesCtrl = TextEditingController();

    await showMmBottomSheet<void>(
      context: context,
      title: 'Add Festival',
      subtitle: 'Dates are configurable per year',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MmTextField(label: 'Festival Name', controller: nameCtrl),
          const SizedBox(height: AppSpacing.sm),
          MmTextField(
            label: 'Date (YYYY-MM-DD)',
            controller: dateCtrl,
            hintText: '2026-11-08',
          ),
          const SizedBox(height: AppSpacing.sm),
          MmTextField(
            label: 'Special Meal Notes (Optional)',
            controller: notesCtrl,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.md),
          MmPrimaryButton(
            label: 'Save Festival',
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  dateCtrl.text.trim().isEmpty) {
                return;
              }
              await widget.service.saveFestival(
                familyId: widget.familyId,
                nameEn: nameCtrl.text,
                eventDateIso: dateCtrl.text.trim(),
                notes: notesCtrl.text,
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

  Future<void> _addFastingSheet() async {
    final TextEditingController dateCtrl =
        TextEditingController(text: '2026-12-25');
    final TextEditingController notesCtrl = TextEditingController();
    String rule = 'sattvic';

    await showMmBottomSheet<void>(
      context: context,
      title: 'Add Fasting Day',
      subtitle: 'Configure household-specific fasting rules',
      child: StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MmTextField(label: 'Date (YYYY-MM-DD)', controller: dateCtrl),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: rule,
              decoration: const InputDecoration(labelText: 'Fasting Rule'),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'sattvic', child: Text('Sattvic')),
                DropdownMenuItem(
                  value: 'no_onion_garlic',
                  child: Text('No Onion / Garlic'),
                ),
                DropdownMenuItem(value: 'fruit_only', child: Text('Fruit Only')),
                DropdownMenuItem(value: 'light_veg', child: Text('Light Veg')),
              ],
              onChanged: (v) {
                if (v != null) setSheetState(() => rule = v);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            MmTextField(
              label: 'Permitted / Excluded Notes',
              controller: notesCtrl,
              hintText: 'e.g., Exclude: onion, garlic',
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.md),
            MmPrimaryButton(
              label: 'Save Fasting Day',
              onPressed: () async {
                if (dateCtrl.text.trim().isEmpty) return;
                await widget.service.saveFastingDay(
                  familyId: widget.familyId,
                  fastDateIso: dateCtrl.text.trim(),
                  ruleType: rule,
                  notes: notesCtrl.text,
                );
                if (!mounted) return;
                Navigator.of(context).pop();
                _load();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Festivals & Fasting'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const <Tab>[
            Tab(text: 'Festivals'),
            Tab(text: 'Fasting Days'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _tabs.index == 0 ? _addFestivalSheet() : _addFastingSheet(),
        icon: const Icon(Icons.add_rounded),
        label: Text(_tabs.index == 0 ? 'Add Festival' : 'Add Fasting'),
      ),
      body: _loading
          ? const MmLoadingState(message: 'Loading calendar...')
          : TabBarView(
              controller: _tabs,
              children: [
                _festivals.isEmpty
                    ? MmEmptyState(
                        icon: Icons.celebration_outlined,
                        title: 'No Festivals Added',
                        message: 'Add upcoming festivals with editable dates.',
                        actionLabel: 'Add Festival',
                        onActionTap: _addFestivalSheet,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _festivals.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (ctx, i) {
                          final Festival f = _festivals[i];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colors.goldContainer,
                                child: Icon(
                                  Icons.celebration_outlined,
                                  color: colors.goldOnSurfaceText,
                                ),
                              ),
                              title: Text(
                                f.nameTa != null
                                    ? '${f.nameEn} (${f.nameTa})'
                                    : f.nameEn,
                              ),
                              subtitle: Text(
                                '${f.eventDate}'
                                '${f.preferredCuisine != null ? " • ${f.preferredCuisine}" : ""}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () async {
                                  await widget.service.deleteFestival(f.id);
                                  _load();
                                },
                              ),
                            ),
                          );
                        },
                      ),
                _fastingDays.isEmpty
                    ? MmEmptyState(
                        icon: Icons.spa_outlined,
                        title: 'No Fasting Days',
                        message:
                            'Add fasting days and rules; MealMatrix never '
                            'overrides allergy safety.',
                        actionLabel: 'Add Fasting Day',
                        onActionTap: _addFastingSheet,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: _fastingDays.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (ctx, i) {
                          final FastingDay f = _fastingDays[i];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colors.aubergineSurface,
                                child: Icon(
                                  Icons.spa_outlined,
                                  color: colors.goldOnSurfaceText,
                                ),
                              ),
                              title: Text(f.ruleType.replaceAll('_', ' ').toUpperCase()),
                              subtitle: Text(
                                '${f.fastDate}${f.notes != null ? " • ${f.notes}" : ""}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () async {
                                  await widget.service.deleteFastingDay(f.id);
                                  _load();
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
    );
  }
}
