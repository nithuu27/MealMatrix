import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/family_management_service.dart';

/// Detailed profile screen for a single family member with Edit & Delete actions.
class MemberProfileScreen extends StatelessWidget {
  const MemberProfileScreen({
    super.key,
    required this.details,
    required this.onEdit,
    required this.onDeleteConfirmed,
  });

  final FamilyMemberDetails details;
  final VoidCallback onEdit;
  final Future<void> Function() onDeleteConfirmed;

  Future<void> _confirmDelete(BuildContext context) async {
    final bool confirmed = await showMmConfirmDialog(
      context: context,
      title: 'Delete Member?',
      message:
          'Remove ${details.member.name} along with their preferences and '
          'allergy records? Other family members and recipes will not be '
          'affected.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    await onDeleteConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Member Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Delete Member',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: context.colorScheme.error,
            ),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 640,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: AppSpacing.cardPaddingLg,
                    child: Column(
                      children: [
                        MmProfileAvatar(
                          name: details.member.name,
                          size: 76,
                          showGoldRing: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          details.member.name,
                          style: context.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${details.member.relationship} • '
                          '${details.member.ageGroup}',
                          style: context.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Chip(
                          avatar: Icon(
                            Icons.eco_outlined,
                            size: 16,
                            color: colors.goldOnSurfaceText,
                          ),
                          label: Text(details.member.dietType),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _DetailSectionCard(
                  title: 'Food Preferences',
                  icon: Icons.favorite_outline_rounded,
                  emptyText: 'No food preferences added yet.',
                  items: details.likes,
                ),
                const SizedBox(height: AppSpacing.sm),
                _DetailSectionCard(
                  title: 'Disliked Ingredients',
                  icon: Icons.block_outlined,
                  emptyText: 'No disliked ingredients recorded.',
                  items: details.dislikes,
                ),
                const SizedBox(height: AppSpacing.sm),
                _DetailSectionCard(
                  title: 'Allergies',
                  icon: Icons.warning_amber_rounded,
                  emptyText: 'No allergies recorded.',
                  items: details.allergies
                      .map((a) => '${a.allergenName} (${a.severity})')
                      .toList(growable: false),
                  highlightWarning: details.allergies.isNotEmpty,
                ),
                if (details.member.notes != null &&
                    details.member.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPaddingLg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notes', style: context.textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            details.member.notes!,
                            style: context.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                MmPrimaryButton(
                  label: 'Edit Profile',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                const SizedBox(height: AppSpacing.xs),
                MmSecondaryButton(
                  label: 'Delete Member',
                  icon: Icons.delete_outline_rounded,
                  onPressed: () => _confirmDelete(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.title,
    required this.icon,
    required this.emptyText,
    required this.items,
    this.highlightWarning = false,
  });

  final String title;
  final IconData icon;
  final String emptyText;
  final List<String> items;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: highlightWarning
                      ? context.colorScheme.error
                      : colors.goldOnSurfaceText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(title, style: context.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (items.isEmpty)
              Text(emptyText, style: context.textTheme.bodySmall)
            else
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: items
                    .map(
                      (label) => Chip(
                        label: Text(label),
                        backgroundColor: highlightWarning
                            ? colors.warningContainer
                            : colors.warmStoneSurface,
                      ),
                    )
                    .toList(growable: false),
              ),
          ],
        ),
      ),
    );
  }
}
