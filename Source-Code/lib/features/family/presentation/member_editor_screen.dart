import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/family_management_service.dart';

/// Add or edit a family member with relationship, diet, preferences & allergies.
class MemberEditorScreen extends StatefulWidget {
  const MemberEditorScreen({
    super.key,
    required this.familyId,
    required this.familyService,
    required this.onSaved,
    this.existing,
  });

  final String familyId;
  final FamilyManagementService familyService;
  final FamilyMemberDetails? existing;
  final ValueChanged<FamilyMemberDetails> onSaved;

  static const List<String> relationshipOptions = <String>[
    'Father',
    'Mother',
    'Son',
    'Daughter',
    'Grandfather',
    'Grandmother',
    'Spouse',
    'Sibling',
    'Other',
  ];

  static const List<String> dietOptions = <String>[
    'Vegetarian',
    'Vegan',
    'Eggetarian',
    'Non-Vegetarian',
  ];

  @override
  State<MemberEditorScreen> createState() => _MemberEditorScreenState();
}

class _MemberEditorScreenState extends State<MemberEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _customRelationshipController;
  late final TextEditingController _likesController;
  late final TextEditingController _dislikesController;
  late final TextEditingController _allergyNameController;
  late final TextEditingController _notesController;

  late String _relationship;
  late String _dietType;
  String _allergySeverity = 'moderate';
  late List<({String name, String severity})> _allergies;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final FamilyMemberDetails? details = widget.existing;
    final String existingRel = details?.member.relationship ?? 'Father';
    final bool isKnown =
        MemberEditorScreen.relationshipOptions.contains(existingRel);

    _relationship = isKnown ? existingRel : 'Other';
    _dietType = details?.member.dietType ?? 'Vegetarian';
    _nameController = TextEditingController(text: details?.member.name ?? '');
    _ageController =
        TextEditingController(text: details?.member.ageGroup ?? 'Adult');
    _customRelationshipController =
        TextEditingController(text: isKnown ? '' : existingRel);
    _likesController =
        TextEditingController(text: (details?.likes ?? const []).join(', '));
    _dislikesController =
        TextEditingController(text: (details?.dislikes ?? const []).join(', '));
    _allergyNameController = TextEditingController();
    _notesController =
        TextEditingController(text: details?.member.notes ?? '');
    _allergies = (details?.allergies ?? const [])
        .map((a) => (name: a.allergenName, severity: a.severity))
        .toList(growable: true);
  }

  List<String> _splitCsv(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList(growable: false);

  void _addAllergy() {
    final String clean = _allergyNameController.text.trim();
    if (clean.isEmpty) return;
    if (_allergies.any((a) => a.name.toLowerCase() == clean.toLowerCase())) {
      MmFeedback.showInfo(context, '$clean is already added.');
      return;
    }
    setState(() {
      _allergies.add((name: clean, severity: _allergySeverity));
      _allergyNameController.clear();
    });
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final String resolvedRelationship = _relationship == 'Other' &&
              _customRelationshipController.text.trim().isNotEmpty
          ? _customRelationshipController.text.trim()
          : _relationship;

      final FamilyMemberDetails saved = await widget.familyService.saveMember(
        existingMemberId: widget.existing?.member.id,
        familyId: widget.familyId,
        name: _nameController.text,
        relationship: resolvedRelationship,
        ageGroup: _ageController.text.trim().isEmpty
            ? 'Adult'
            : _ageController.text.trim(),
        dietType: _dietType,
        notes: _notesController.text,
        likedFoods: _splitCsv(_likesController.text),
        dislikedIngredients: _splitCsv(_dislikesController.text),
        allergies: _allergies,
      );
      if (!mounted) return;
      MmFeedback.showSuccess(
        context,
        widget.existing == null
            ? 'Family member added.'
            : 'Member profile updated.',
      );
      widget.onSaved(saved);
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      MmFeedback.showError(context, 'Could not save family member.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _customRelationshipController.dispose();
    _likesController.dispose();
    _dislikesController.dispose();
    _allergyNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Add Member' : 'Edit Member'),
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 600,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MmTextField(
                    label: 'Full Name',
                    controller: _nameController,
                    hintText: 'Enter member name',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter a name.' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: _relationship,
                    decoration: const InputDecoration(
                      labelText: 'Relationship',
                      prefixIcon: Icon(Icons.family_restroom_outlined, size: 20),
                    ),
                    items: MemberEditorScreen.relationshipOptions
                        .map(
                          (rel) => DropdownMenuItem<String>(
                            value: rel,
                            child: Text(rel),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (v) {
                      if (v != null) setState(() => _relationship = v);
                    },
                  ),
                  if (_relationship == 'Other') ...[
                    const SizedBox(height: AppSpacing.md),
                    MmTextField(
                      label: 'Custom Relationship (Optional)',
                      controller: _customRelationshipController,
                      hintText: 'e.g., Aunt, Cousin',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Age / Age Group (Optional)',
                    controller: _ageController,
                    hintText: 'e.g., Child, Adult, Senior, 32',
                    prefixIcon: Icons.cake_outlined,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: _dietType,
                    decoration: const InputDecoration(
                      labelText: 'Dietary Category',
                      prefixIcon: Icon(Icons.eco_outlined, size: 20),
                    ),
                    items: MemberEditorScreen.dietOptions
                        .map(
                          (d) => DropdownMenuItem<String>(
                            value: d,
                            child: Text(d),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (v) {
                      if (v != null) setState(() => _dietType = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Preferred Foods (comma-separated)',
                    controller: _likesController,
                    hintText: 'e.g., Dosa, Pongal, Rasam',
                    prefixIcon: Icons.favorite_outline_rounded,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Disliked Ingredients (comma-separated)',
                    controller: _dislikesController,
                    hintText: 'e.g., Bitter gourd, Brinjal',
                    prefixIcon: Icons.block_outlined,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const MmSectionHeading(
                    title: 'Allergies',
                    subtitle: 'Strict exclusions applied during meal planning',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: MmTextField(
                          label: 'Allergen',
                          controller: _allergyNameController,
                          hintText: 'e.g., Peanut, Dairy',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _allergySeverity,
                          decoration: const InputDecoration(
                            labelText: 'Severity',
                          ),
                          items: const <DropdownMenuItem<String>>[
                            DropdownMenuItem(value: 'mild', child: Text('Mild')),
                            DropdownMenuItem(
                              value: 'moderate',
                              child: Text('Moderate'),
                            ),
                            DropdownMenuItem(
                              value: 'severe',
                              child: Text('Severe'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _allergySeverity = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _addAllergy,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Allergy'),
                    ),
                  ),
                  if (_allergies.isNotEmpty) ...[
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _allergies
                          .map(
                            (a) => InputChip(
                              label: Text('${a.name} (${a.severity})'),
                              backgroundColor: colors.warningContainer,
                              onDeleted: () =>
                                  setState(() => _allergies.remove(a)),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  MmTextField(
                    label: 'Additional Notes (Optional)',
                    controller: _notesController,
                    hintText: 'Spice preference, fasting notes, etc.',
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  MmPrimaryButton(
                    label: widget.existing == null
                        ? 'Add Member'
                        : 'Save Changes',
                    icon: Icons.check_rounded,
                    isLoading: _saving,
                    onPressed: _submit,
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
