import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/family_management_service.dart';
import 'family_setup_screen.dart';
import 'member_editor_screen.dart';
import 'member_profile_screen.dart';

/// Main Family tab screen providing real household CRUD, member profiles,
/// allergy indicators, and local family code display.
class FamilyDashboardScreen extends StatefulWidget {
  const FamilyDashboardScreen({
    super.key,
    required this.adminId,
    required this.familyService,
    this.onFamilyChanged,
  });

  final String adminId;
  final FamilyManagementService familyService;
  final VoidCallback? onFamilyChanged;

  @override
  State<FamilyDashboardScreen> createState() => _FamilyDashboardScreenState();
}

class _FamilyDashboardScreenState extends State<FamilyDashboardScreen> {
  Family? _family;
  List<FamilyMemberDetails> _members = const <FamilyMemberDetails>[];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final Family? fam =
          await widget.familyService.getPrimaryFamily(widget.adminId);
      final List<FamilyMemberDetails> list = fam == null
          ? const <FamilyMemberDetails>[]
          : await widget.familyService.listMemberDetails(fam.id);
      if (!mounted) return;
      setState(() {
        _family = fam;
        _members = list;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _openFamilySetup({Family? existing}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => FamilySetupScreen(
          adminId: widget.adminId,
          familyService: widget.familyService,
          existingFamily: existing,
          onSaved: (_) {
            Navigator.of(routeContext).pop();
            widget.onFamilyChanged?.call();
            _load();
          },
        ),
      ),
    );
  }

  void _openMemberEditor({FamilyMemberDetails? existing}) {
    final Family? fam = _family;
    if (fam == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => MemberEditorScreen(
          familyId: fam.id,
          familyService: widget.familyService,
          existing: existing,
          onSaved: (_) {
            Navigator.of(routeContext).pop();
            widget.onFamilyChanged?.call();
            _load();
          },
        ),
      ),
    );
  }

  void _openMemberProfile(FamilyMemberDetails details) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => MemberProfileScreen(
          details: details,
          onEdit: () {
            Navigator.of(routeContext).pop();
            _openMemberEditor(existing: details);
          },
          onDeleteConfirmed: () async {
            await widget.familyService.deleteMember(details.member.id);
            if (!mounted) return;
            Navigator.of(routeContext).pop();
            MmFeedback.showSuccess(
              context,
              '${details.member.name} removed from family.',
            );
            widget.onFamilyChanged?.call();
            _load();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: MmLoadingState(message: 'Loading family details...'),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: MmEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could Not Load Family',
          message: 'Please retry to fetch your saved household records.',
          actionLabel: 'Retry',
          onActionTap: () {
            setState(() => _loading = true);
            _load();
          },
        ),
      );
    }

    final Family? family = _family;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family'),
        actions: [
          if (family != null)
            IconButton(
              tooltip: 'Edit Family',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _openFamilySetup(existing: family),
            ),
        ],
      ),
      floatingActionButton: family == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openMemberEditor(),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add Member'),
            ),
      body: SafeArea(
        child: family == null
            ? MmEmptyState(
                icon: Icons.groups_outlined,
                title: 'Create Your Family',
                message:
                    'Set up your household first so you can add members, '
                    'preferences and allergy protection.',
                actionLabel: 'Create Family',
                onActionTap: () => _openFamilySetup(),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: MmResponsiveContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Family Header Card ─────────────────────────────
                        Container(
                          padding: AppSpacing.cardPaddingLg,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: <Color>[
                                AppColors.aubergine,
                                AppColors.aubergineDeep,
                              ],
                            ),
                            borderRadius: AppRadius.borderXl,
                            border: Border.all(
                              color: AppColors.champagneGold
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      family.name,
                                      style: context.textTheme.headlineMedium
                                          ?.copyWith(color: AppColors.white),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit Family',
                                    onPressed: () =>
                                        _openFamilySetup(existing: family),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: AppColors.champagneGoldLight,
                                    ),
                                  ),
                                ],
                              ),
                              if (family.description != null &&
                                  family.description!.isNotEmpty) ...[
                                Text(
                                  family.description!,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.warmStone,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                              Text(
                                '${_members.length} of ${family.expectedMembers} '
                                'members added'
                                '${family.region != null ? " • ${family.region}" : ""}',
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: AppColors.champagneGoldLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // ── Local Family Identification Code ───────────────
                        if (family.familyCode != null)
                          Card(
                            child: Padding(
                              padding: AppSpacing.cardPadding,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.qr_code_2_rounded,
                                    color: colors.goldOnSurfaceText,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Family Code: ${family.familyCode}',
                                          style: context.textTheme.titleSmall,
                                        ),
                                        Text(
                                          'Local reference code only (no online '
                                          'multi-device sync yet).',
                                          style: context.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy Family Code',
                                    icon: const Icon(Icons.copy_rounded, size: 19),
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: family.familyCode!),
                                      );
                                      MmFeedback.showInfo(
                                        context,
                                        'Family code copied.',
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.lg),

                        MmSectionHeading(
                          title: 'Members',
                          subtitle: '${_members.length} total',
                          actionLabel: 'Add Member',
                          onActionTap: () => _openMemberEditor(),
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        if (_members.isEmpty)
                          Card(
                            child: MmEmptyState(
                              icon: Icons.person_add_outlined,
                              title: 'No Members Added Yet',
                              message:
                                  'Add each family member to tailor meals to '
                                  'their tastes and allergy safety.',
                              actionLabel: 'Add First Member',
                              onActionTap: () => _openMemberEditor(),
                            ),
                          )
                        else
                          ..._members.map(
                            (details) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.xs),
                              child: Card(
                                child: ListTile(
                                  leading: MmProfileAvatar(
                                    name: details.member.name,
                                    size: 42,
                                  ),
                                  title: Text(details.member.name),
                                  subtitle: Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '${details.member.relationship} • '
                                        '${details.member.dietType}',
                                      ),
                                      if (details.allergies.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.warningContainer,
                                            borderRadius: AppRadius.borderPill,
                                          ),
                                          child: Text(
                                            '${details.allergies.length} allergy',
                                            style: context.textTheme.labelSmall
                                                ?.copyWith(
                                              color: context.colorScheme.error,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: () => _openMemberProfile(details),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
