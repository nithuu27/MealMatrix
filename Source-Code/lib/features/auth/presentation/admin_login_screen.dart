import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mm_buttons.dart';
import '../../../core/widgets/mm_inputs.dart';
import '../../../core/widgets/mm_official_logo.dart';
import '../../../core/widgets/mm_state_views.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../domain/admin_auth_service.dart';
import '../domain/admin_repository.dart';

/// Secure local administrator login screen following the MealMatrix design system.
///
/// - Verifies submitted credentials against the stored PBKDF2-HMAC-SHA256 hash.
/// - Shows `Create Account` strictly when initial registration is still allowed.
/// - Displays generic error messages to avoid revealing whether an account exists.
/// - Prevents accidental duplicate login submissions.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    super.key,
    required this.authService,
    required this.adminRepository,
    required this.onLoginSuccess,
    required this.onForgotPassword,
    this.onCreateAccount,
    this.logoAssetPath,
  });

  final AdminAuthService authService;
  final AdminRepository adminRepository;
  final ValueChanged<AdminSession> onLoginSuccess;
  final VoidCallback onForgotPassword;
  final VoidCallback? onCreateAccount;
  final String? logoAssetPath;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _isSubmitting = false;
  bool _canShowCreateAccount = false;

  @override
  void initState() {
    super.initState();
    _checkRegistrationEligibility();
  }

  Future<void> _checkRegistrationEligibility() async {
    if (widget.onCreateAccount == null) return;
    try {
      final bool hasAdmin = await widget.adminRepository.hasAdmin();
      if (!mounted) return;
      setState(() => _canShowCreateAccount = !hasAdmin);
    } catch (_) {
      // Fail closed: never expose registration link on read error.
      if (!mounted) return;
      setState(() => _canShowCreateAccount = false);
    }
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting) return;
    final bool valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() => _isSubmitting = true);
    try {
      final AdminSession session = await widget.authService.login(
        LoginInput(
          identifier: _identifierController.text,
          password: _passwordController.text,
          rememberMe: _rememberMe,
        ),
      );
      if (!mounted) return;
      _passwordController.clear();
      widget.onLoginSuccess(session);
    } on AdminAuthException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      MmFeedback.showError(
        context,
        'Unable to sign in right now. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: MmResponsiveContainer(
              maxWidth: 480,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: MmOfficialLogo(
                          assetPath: widget.logoAssetPath ??
                              MmOfficialLogo.defaultAssetPath,
                          width: 88,
                          height: 88,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Welcome Back',
                        textAlign: TextAlign.center,
                        style: context.textTheme.displaySmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Sign in with your MealMatrix local administrator '
                        'account.',
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: AppSpacing.cardPaddingLg,
                        decoration: BoxDecoration(
                          color: context.isDarkMode
                              ? AppColors.darkSurfaceElevated
                              : AppColors.white,
                          borderRadius: AppRadius.borderLg,
                          border: Border.all(color: colors.cardBorder),
                          boxShadow: context.isDarkMode
                              ? AppShadows.cardDark
                              : AppShadows.cardLight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MmTextField(
                              label: 'Email or Mobile Number',
                              controller: _identifierController,
                              hintText: 'admin@example.com or 9876543210',
                              prefixIcon: Icons.person_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return 'Enter your email or mobile number.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            MmPasswordField(
                              label: 'Password',
                              controller: _passwordController,
                              hintText: 'Enter your password',
                              textInputAction: TextInputAction.done,
                              validator: (value) {
                                if ((value ?? '').isEmpty) {
                                  return 'Enter your password.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                InkWell(
                                  borderRadius: AppRadius.borderXs,
                                  onTap: _isSubmitting
                                      ? null
                                      : () => setState(
                                            () => _rememberMe = !_rememberMe,
                                          ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _rememberMe,
                                        onChanged: _isSubmitting
                                            ? null
                                            : (value) => setState(
                                                  () => _rememberMe =
                                                      value ?? false,
                                                ),
                                      ),
                                      Text(
                                        'Remember me',
                                        style: context.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : widget.onForgotPassword,
                                  child: const Text('Forgot Password?'),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            MmPrimaryButton(
                              label: 'Login',
                              icon: Icons.login_rounded,
                              isLoading: _isSubmitting,
                              onPressed: _handleLogin,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Offline-first device authentication • Not a cloud login.',
                        textAlign: TextAlign.center,
                        style: context.textTheme.labelSmall,
                      ),
                      if (_canShowCreateAccount &&
                          widget.onCreateAccount != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : widget.onCreateAccount,
                            child: const Text('Create Account'),
                          ),
                        ),
                      ],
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
