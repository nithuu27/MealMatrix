import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mm_official_logo.dart';
import '../../auth/domain/admin_auth_service.dart';
import '../../auth/domain/admin_repository.dart';
import '../data/onboarding_preferences.dart';

/// Destination computed by [SplashScreen] after reading local state.
enum StartupDestination {
  onboarding,
  adminRegistration,
  adminLogin,
  dashboard,
}

/// Premium animated splash screen that resolves the initial route without
/// bypassing authentication or introducing unnecessary delays.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onboardingPreferences,
    required this.adminRepository,
    required this.onResolved,
    this.authService,
    this.logoAssetPath,
    this.minimumDisplayDuration = const Duration(milliseconds: 850),
  });

  final OnboardingPreferences onboardingPreferences;
  final AdminRepository adminRepository;
  final AdminAuthService? authService;
  final ValueChanged<StartupDestination> onResolved;
  final String? logoAssetPath;
  final Duration minimumDisplayDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.standardCurve,
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 0.92,
    end: 1.0,
  ).animate(
    CurvedAnimation(parent: _controller, curve: AppMotion.standardCurve),
  );

  bool _hasResolved = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    unawaited(_resolveDestination());
  }

  Future<void> _resolveDestination() async {
    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      Future<void>.delayed(widget.minimumDisplayDuration).then((_) => true),
      widget.onboardingPreferences.isCompleted(),
      widget.adminRepository.hasAdmin(),
      widget.authService?.restoreActiveSession() ?? Future<Object?>.value(null),
    ]);

    if (!mounted || _hasResolved) return;
    _hasResolved = true;

    final bool onboardingCompleted = results[1]! as bool;
    final bool hasAdmin = results[2]! as bool;
    final AdminSession? activeSession = results[3] as AdminSession?;

    final StartupDestination destination;
    if (!onboardingCompleted) {
      destination = StartupDestination.onboarding;
    } else if (!hasAdmin) {
      destination = StartupDestination.adminRegistration;
    } else if (activeSession != null) {
      destination = StartupDestination.dashboard;
    } else {
      destination = StartupDestination.adminLogin;
    }

    widget.onResolved(destination);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final Color background =
        isDark ? AppColors.darkBackground : AppColors.aubergineDeep;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const <Color>[
                      AppColors.darkBackground,
                      AppColors.aubergineDeep,
                    ]
                  : const <Color>[
                      AppColors.aubergine,
                      AppColors.aubergineDeep,
                    ],
            ),
          ),
          child: Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MmOfficialLogo(
                        assetPath:
                            widget.logoAssetPath ?? MmOfficialLogo.defaultAssetPath,
                        width: 112,
                        height: 112,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'MealMatrix',
                        textAlign: TextAlign.center,
                        style: context.textTheme.displaySmall?.copyWith(
                          color: AppColors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Plan Together. Eat Better. Waste Less.',
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: AppColors.champagneGoldLight,
                          letterSpacing: 0.25,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.champagneGold,
                          backgroundColor:
                              AppColors.warmStone.withValues(alpha: 0.2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
