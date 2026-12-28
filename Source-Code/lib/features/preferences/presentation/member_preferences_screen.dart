import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/preferences_service.dart';
import '../domain/ingredient_safety_service.dart';

/// Configures a family member's food preference, dietary goals, disliked
/// ingredients, and allergy safety rules (clearly separated from dislikes).
class MemberPreferencesScreen extends StatefulWidget {
  const MemberPreferencesScreen({
    super.key,
    required this.member,
    required this.service,
    this.onChanged,
  });

  final FamilyMember member;
  final PreferencesService service;
  final VoidCallback? onChanged;

  @override
  State<MemberPreferencesScreen> createState() =>
      _MemberPreferencesScreenState();
}

class _MemberPreferencesScreenState extends State<MemberPreferencesScreen> {
  late FamilyMember _member;
  List<FoodPreference> _prefs = const <FoodPreference>[];
  List<Allergy> _allergies = const <Allergy>[];
  bool _loading = true;

  final TextEditingController _customDietController = TextEditingController();
  final TextEditingController _customAllergenController =
      TextEditingController();
  final TextEditingController _allergyNotesController = TextEditingController();
  final TextEditingController _dislikeController = TextEditingController();
  String _selectedSeverity = 'severe';

  @override
  void initState() {
    super.initState();
    _member = widget.member;
    _reload();
  }

  Future<void> _reload() async {
    final List<FoodPreference> prefs =
        await widget.service.getPreferences(_member.id);
    final List<Allergy> allergies =
        await widget.service.getAllergies(_member.id);
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _allergies = allergies;
      _loading = false;
    });
  }

  Future<void> _setDiet(String diet) async {
    try {
      final FamilyMember updated =
          await widget.service.updateDietType(_member, diet);
      if (!mounted) return;
      setState(() => _member = updated);
      widget.onChanged?.call();
      MmFeedback.showSuccess(context, 'Food preference saved: $diet');
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    }
  }

  Future<void> _addPref(String type, String value) async {
    final String clean = value.trim();
    if (clean.isEmpty) return;
    try {
      await widget.service.addPreference(
        memberId: _member.id,
        preferenceType: type,
        value: clean,
      );
      _dislikeController.clear();
      await _reload();
      widget.onChanged?.call();
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    }
  }

  Future<void> _addAllergy(String name) async {
    final String clean = name.trim();
    if (clean.isEmpty) return;
    try {
      await widget.service.addAllergy(
        memberId: _member.id,
        allergenName: clean,
        severity: _selectedSeverity,
        notes: _allergyNotesController.text,
      );
      _customAllergenController.clear();
      _allergyNotesController.clear();
      await _reload();
      widget.onChanged?.call();
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Allergy recorded: $clean');
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    }
  }

  Future<void> _deleteAllergy(Allergy allergy) async {
    final bool ok = await showMmConfirmDialog(
      context: context,
      title: 'Remove Allergy?',
      message:
          'Removing ${allergy.allergenName} allows recipes containing it to '
          'appear in meal suggestions for ${_member.name}. Continue?',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!ok) return;
    await widget.service.deleteAllergy(allergy.id);
    await _reload();
    widget.onChanged?.call();
  }

  @override
  void dispose() {
    _customDietController.dispose();
    _customAllergenController.dispose();
    _allergyNotesController.dispose();
    _dislikeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    final List<FoodPreference> goals =
        _prefs.where((p) => p.preferenceType == 'cuisine').toList();
    final List<FoodPreference> dislikes =
        _prefs.where((p) => p.preferenceType == 'dislike').toList();

    return Scaffold(
      appBar: AppBar(title: Text('${_member.name} • Preferences')),
      body: SafeArea(
        child: _loading
            ? const MmLoadingState(message: 'Loading preferences...')
            : MmResponsiveContainer(
                maxWidth: 720,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Food Preference ─────────────────────────────────
                      const MmSectionHeading(
                        title: 'Food Preference',
                        subtitle: 'Select one primary classification',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: PreferenceOptions.foodTypes
                            .map(
                              (opt) => ChoiceChip(
                                label: Text(opt),
                                selected: _member.dietType.toLowerCase() ==
                                    opt.toLowerCase(),
                                onSelected: (_) => _setDiet(opt),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: MmTextField(
                              label: 'Custom preference',
                              controller: _customDietController,
                              hintText: 'e.g., Millet-based',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          MmPrimaryButton(
                            label: 'Save',
                            fullWidth: false,
                            onPressed: () {
                              _setDiet(_customDietController.text);
                              _customDietController.clear();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ── Dietary Requirements (Planning Only) ─────────────
                      const MmSectionHeading(
                        title: 'Dietary Requirements',
                        subtitle:
                            'Planning preferences only (not medical advice)',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: PreferenceOptions.dietaryGoals.map((goal) {
                          FoodPreference? matched;
                          for (final FoodPreference g in goals) {
                            if (g.value.toLowerCase() == goal.toLowerCase()) {
                              matched = g;
                              break;
                            }
                          }
                          return FilterChip(
                            label: Text(goal),
                            selected: matched != null,
                            onSelected: (selected) async {
                              if (selected) {
                                await _addPref('cuisine', goal);
                              } else if (matched != null) {
                                await widget.service.deletePreference(matched.id);
                                await _reload();
                                widget.onChanged?.call();
                              }
                            },
                          );
                        }).toList(growable: false),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ── Allergies (HIGHEST PRIORITY) ─────────────────────
                      Container(
                        padding: AppSpacing.cardPaddingLg,
                        decoration: BoxDecoration(
                          color: colors.warningContainer,
                          borderRadius: AppRadius.borderLg,
                          border: Border.all(
                            color: context.colorScheme.error
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  color: context.colorScheme.error,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    'Allergy Protection (Highest Priority)',
                                    style: context.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              SafetyCheckResult.medicalDisclaimer,
                              style: context.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedSeverity,
                              decoration: const InputDecoration(
                                labelText: 'Warning Level',
                              ),
                              items: const <DropdownMenuItem<String>>[
                                DropdownMenuItem(
                                    value: 'mild', child: Text('Mild')),
                                DropdownMenuItem(
                                    value: 'moderate', child: Text('Moderate')),
                                DropdownMenuItem(
                                    value: 'severe', child: Text('Severe')),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedSeverity = v);
                                }
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: CommonAllergens.standard
                                  .map(
                                    (allergen) => ActionChip(
                                      avatar: const Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                      ),
                                      label: Text(allergen),
                                      onPressed: () => _addAllergy(allergen),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            MmTextField(
                              label: 'Custom Allergen',
                              controller: _customAllergenController,
                              hintText: 'e.g., Mustard seed',
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            MmTextField(
                              label: 'Notes (Optional)',
                              controller: _allergyNotesController,
                              hintText: 'Reaction note or label reminder',
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: MmPrimaryButton(
                                label: 'Add Custom Allergen',
                                fullWidth: false,
                                icon: Icons.warning_amber_rounded,
                                onPressed: () =>
                                    _addAllergy(_customAllergenController.text),
                              ),
                            ),
                            if (_allergies.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: _allergies
                                    .map(
                                      (a) => InputChip(
                                        backgroundColor: context.isDarkMode
                                            ? AppColors.darkSurfaceElevated
                                            : AppColors.white,
                                        label: Text(
                                          '${a.allergenName} (${a.severity})',
                                        ),
                                        onDeleted: () => _deleteAllergy(a),
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // ── Disliked Ingredients (NOT Allergies) ────────────
                      const MmSectionHeading(
                        title: 'Disliked Ingredients',
                        subtitle:
                            'Avoided when alternatives exist — separate from '
                            'allergies',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: PreferenceOptions.commonDislikes
                            .map(
                              (item) => ActionChip(
                                label: Text(item),
                                onPressed: () => _addPref('dislike', item),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: MmTextField(
                              label: 'Add disliked ingredient',
                              controller: _dislikeController,
                              hintText: 'e.g., Fenugreek',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          MmSecondaryButton(
                            label: 'Add',
                            fullWidth: false,
                            onPressed: () =>
                                _addPref('dislike', _dislikeController.text),
                          ),
                        ],
                      ),
                      if (dislikes.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: dislikes
                              .map(
                                (d) => InputChip(
                                  label: Text(d.value),
                                  onDeleted: () async {
                                    await widget.service.deletePreference(d.id);
                                    await _reload();
                                    widget.onChanged?.call();
                                  },
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
