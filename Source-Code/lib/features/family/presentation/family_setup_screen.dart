import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/family_management_service.dart';

/// Create or edit the household profile linked to the authenticated admin.
class FamilySetupScreen extends StatefulWidget {
  const FamilySetupScreen({
    super.key,
    required this.adminId,
    required this.familyService,
    required this.onSaved,
    this.existingFamily,
  });

  final String adminId;
  final FamilyManagementService familyService;
  final Family? existingFamily;
  final ValueChanged<Family> onSaved;

  @override
  State<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends State<FamilySetupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _expectedController;
  late final TextEditingController _regionController;
  bool _saving = false;

  bool get _isEditing => widget.existingFamily != null;

  @override
  void initState() {
    super.initState();
    final Family? f = widget.existingFamily;
    _nameController = TextEditingController(text: f?.name ?? '');
    _descriptionController = TextEditingController(text: f?.description ?? '');
    _expectedController =
        TextEditingController(text: '${f?.expectedMembers ?? 4}');
    _regionController = TextEditingController(text: f?.region ?? '');
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final int expected = int.parse(_expectedController.text.trim());
      final Family saved = _isEditing
          ? await widget.familyService.updateFamily(
              widget.existingFamily!,
              name: _nameController.text,
              description: _descriptionController.text,
              expectedMembers: expected,
              region: _regionController.text,
            )
          : await widget.familyService.createFamily(
              adminId: widget.adminId,
              name: _nameController.text,
              description: _descriptionController.text,
              expectedMembers: expected,
              region: _regionController.text,
            );
      if (!mounted) return;
      MmFeedback.showSuccess(
        context,
        _isEditing
            ? 'Family details updated.'
            : 'Family profile created successfully.',
      );
      widget.onSaved(saved);
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      MmFeedback.showError(context, 'Could not save family details.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _expectedController.dispose();
    _regionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Family' : 'Set Up Family'),
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 560,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isEditing
                        ? 'Update household details used for meal scaling.'
                        : 'Create your household profile to manage members, '
                            'preferences and allergy protection.',
                    style: context.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MmTextField(
                    label: 'Family Name',
                    controller: _nameController,
                    hintText: 'e.g., Raman Family',
                    prefixIcon: Icons.home_outlined,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Enter a family name.' : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Description (Optional)',
                    controller: _descriptionController,
                    hintText: 'Home cooking style or notes',
                    prefixIcon: Icons.notes_outlined,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Expected Number of Members',
                    controller: _expectedController,
                    hintText: '4',
                    prefixIcon: Icons.groups_outlined,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final int? parsed = int.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 1 || parsed > 30) {
                        return 'Enter a valid number between 1 and 30.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Region / City (Optional)',
                    controller: _regionController,
                    hintText: 'e.g., Coimbatore, Tamil Nadu',
                    prefixIcon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  MmPrimaryButton(
                    label: _isEditing ? 'Save Changes' : 'Create Family',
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
