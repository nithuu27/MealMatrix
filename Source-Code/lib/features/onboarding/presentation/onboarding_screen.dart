import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mm_buttons.dart';
import '../../../core/widgets/mm_official_logo.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../data/onboarding_preferences.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.highlights,
    required this.illustration,
  });

  final String eyebrow;
  final String title;
  final String description;
  final List<String> highlights;
  final Widget illustration;
}

/// Three-step MealMatrix onboarding introduction that persists completion
/// locally and routes into the authentication flow without bypassing it.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onboardingPreferences,
    required this.onFinished,
    this.logoAssetPath,
  });

  final OnboardingPreferences onboardingPreferences;
  final VoidCallback onFinished;
  final String? logoAssetPath;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _isCompleting = false;

  static const int _pageCount = 3;

  List<_OnboardingSlideData> _slides(BuildContext context) {
    return <_OnboardingSlideData>[
      _OnboardingSlideData(
        eyebrow: 'SMART MEAL PLANNING',
        title: 'Plan a balanced week in minutes',
        description:
            'Organize seven days of breakfast, lunch and dinner in one calm, '
            'structured menu without daily cooking stress.',
        highlights: const <String>[
          'Breakfast, lunch & dinner slots',
          'Fewer repeated dishes each week',
          'Adapts to festival & fasting days',
        ],
        illustration: _PlannerIllustration(colors: context.mealColors),
      ),
      _OnboardingSlideData(
        eyebrow: 'FAMILY PREFERENCES',
        title: 'Respect every plate at the table',
        description:
            'Capture each family member’s tastes, dietary habits and allergies '
            'so every generated meal feels safe and thoughtful.',
        highlights: const <String>[
          'Personalized likes & dislikes',
          'Strict allergy protection rules',
          'Household portion scaling',
        ],
        illustration: _FamilyIllustration(colors: context.mealColors),
      ),
      _OnboardingSlideData(
        eyebrow: 'SMART SHOPPING & COOKING',
        title: 'Shop smarter, cook calmly, waste less',
        description:
            'Turn your menu into a combined shopping list, stay on budget, '
            'follow guided cooking timers and make use of leftovers.',
        highlights: const <String>[
          'Automatic combined shopping list',
          'Weekly budget & waste tracking',
          'Guided cooking & step timers',
        ],
        illustration: _ShoppingCookingIllustration(colors: context.mealColors),
      ),
    ];
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      await widget.onboardingPreferences.markCompleted();
      if (!mounted) return;
      widget.onFinished();
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  Future<void> _goNext() async {
    if (_isCompleting) return;
    if (_currentIndex >= _pageCount - 1) {
      await _completeOnboarding();
      return;
    }
    await _pageController.nextPage(
      duration: AppMotion.normal,
      curve: AppMotion.standardCurve,
    );
  }

  Future<void> _goBack() async {
    if (_isCompleting || _currentIndex == 0) return;
    await _pageController.previousPage(
      duration: AppMotion.normal,
      curve: AppMotion.standardCurve,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<_OnboardingSlideData> slides = _slides(context);
    final bool isLast = _currentIndex == slides.length - 1;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 720,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              // ── Top Bar ──────────────────────────────────────────────────
              Row(
                children: [
                  MmOfficialLogo(
                    assetPath:
                        widget.logoAssetPath ?? MmOfficialLogo.defaultAssetPath,
                    width: 40,
                    height: 40,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'MealMatrix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: _isCompleting ? null : _completeOnboarding,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Slides ───────────────────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemBuilder: (context, index) {
                    final _OnboardingSlideData slide = slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                slide.illustration,
                                const SizedBox(height: AppSpacing.xl),
                                Text(
                                  slide.eyebrow,
                                  textAlign: TextAlign.center,
                                  style: context.textTheme.labelSmall?.copyWith(
                                    color: colors.goldOnSurfaceText,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  slide.title,
                                  textAlign: TextAlign.center,
                                  style: context.textTheme.displaySmall,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  slide.description,
                                  textAlign: TextAlign.center,
                                  style: context.textTheme.bodyLarge?.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: slide.highlights
                                      .map(
                                        (text) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.warmStoneSurface,
                                            borderRadius: AppRadius.borderPill,
                                            border: Border.all(
                                              color: colors.cardBorder,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.check_circle_rounded,
                                                size: 15,
                                                color: colors.goldOnSurfaceText,
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  text,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: context
                                                      .textTheme.labelMedium,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(growable: false),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Page Indicator ───────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(slides.length, (index) {
                  final bool active = index == _currentIndex;
                  return AnimatedContainer(
                    duration: AppMotion.fast,
                    curve: AppMotion.standardCurve,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? (context.isDarkMode
                              ? AppColors.champagneGold
                              : AppColors.aubergine)
                          : colors.cardBorder,
                      borderRadius: AppRadius.borderPill,
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Controls ─────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _currentIndex == 0
                        ? const SizedBox.shrink()
                        : MmSecondaryButton(
                            label: 'Back',
                            icon: Icons.arrow_back_rounded,
                            onPressed: _isCompleting ? null : _goBack,
                          ),
                  ),
                  if (_currentIndex > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: _currentIndex == 0 ? 1 : 2,
                    child: MmPrimaryButton(
                      label: isLast ? 'Get Started' : 'Next',
                      icon: isLast
                          ? Icons.arrow_forward_rounded
                          : Icons.chevron_right_rounded,
                      isLoading: _isCompleting,
                      onPressed: _goNext,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }
}

class _IllustrationFrame extends StatelessWidget {
  const _IllustrationFrame({
    required this.colors,
    required this.child,
  });

  final MealMatrixColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.aubergineSurface,
            borderRadius: AppRadius.borderXl,
            border: Border.all(
              color: AppColors.champagneGold.withValues(alpha: 0.35),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _PlannerIllustration extends StatelessWidget {
  const _PlannerIllustration({required this.colors});
  final MealMatrixColors colors;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      colors: colors,
      child: Column(
        children: const <Widget>[
          _MiniMealRow(slot: 'BREAKFAST', dish: 'Idli & Sambar', icon: Icons.wb_sunny_outlined),
          SizedBox(height: AppSpacing.xs),
          _MiniMealRow(slot: 'LUNCH', dish: 'Lemon Rice & Veg Kurma', icon: Icons.lunch_dining_outlined),
          SizedBox(height: AppSpacing.xs),
          _MiniMealRow(slot: 'DINNER', dish: 'Chapati & Dal', icon: Icons.nights_stay_outlined),
        ],
      ),
    );
  }
}

class _FamilyIllustration extends StatelessWidget {
  const _FamilyIllustration({required this.colors});
  final MealMatrixColors colors;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      colors: colors,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const <Widget>[
              _MiniBadgeChip(icon: Icons.favorite_outline_rounded, label: 'Preferences'),
              SizedBox(width: AppSpacing.xs),
              _MiniBadgeChip(icon: Icons.shield_outlined, label: 'Allergy Safe'),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const _MiniMealRow(
            slot: 'DIET GUARD',
            dish: 'Peanut & dairy alerts checked',
            icon: Icons.verified_user_outlined,
          ),
          const SizedBox(height: AppSpacing.xs),
          const _MiniMealRow(
            slot: 'PORTIONS',
            dish: 'Balanced for every member',
            icon: Icons.groups_outlined,
          ),
        ],
      ),
    );
  }
}

class _ShoppingCookingIllustration extends StatelessWidget {
  const _ShoppingCookingIllustration({required this.colors});
  final MealMatrixColors colors;

  @override
  Widget build(BuildContext context) {
    return _IllustrationFrame(
      colors: colors,
      child: Column(
        children: const <Widget>[
          _MiniMealRow(
            slot: 'SHOPPING LIST',
            dish: 'Combined weekly ingredients',
            icon: Icons.shopping_bag_outlined,
          ),
          SizedBox(height: AppSpacing.xs),
          _MiniMealRow(
            slot: 'COOKING TIMER',
            dish: 'Guided steps & live alerts',
            icon: Icons.timer_outlined,
          ),
          SizedBox(height: AppSpacing.xs),
          _MiniMealRow(
            slot: 'WASTE LESS',
            dish: 'Budget & leftover insights',
            icon: Icons.eco_outlined,
          ),
        ],
      ),
    );
  }
}

class _MiniMealRow extends StatelessWidget {
  const _MiniMealRow({
    required this.slot,
    required this.dish,
    required this.icon,
  });

  final String slot;
  final String dish;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final MealMatrixColors colors = context.mealColors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        borderRadius: AppRadius.borderMd,
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.goldContainer,
              borderRadius: AppRadius.borderSm,
            ),
            child: Icon(icon, size: 18, color: colors.goldOnSurfaceText),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: colors.goldOnSurfaceText,
                    letterSpacing: 0.7,
                  ),
                ),
                Text(
                  dish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadgeChip extends StatelessWidget {
  const _MiniBadgeChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.aubergine,
        borderRadius: AppRadius.borderPill,
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.champagneGoldLight),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}
