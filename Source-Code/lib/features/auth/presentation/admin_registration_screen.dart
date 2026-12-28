import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/mm_buttons.dart';
import '../../../core/widgets/mm_inputs.dart';
import '../../../core/widgets/mm_official_logo.dart';
import '../../../core/widgets/mm_overlays.dart';
import '../../../core/widgets/mm_state_views.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../domain/admin_repository.dart';
import '../domain/auth_validators.dart';
import 'widgets/password_strength_meter.dart';

/// Initial administrator registration screen with strict first-admin protection.
///
/// Once an administrator account exists locally, this screen refuses to expose
/// the registration form and directs the user to Admin Login instead.
class AdminRegistrationScreen extends StatefulWidget {
  const AdminRegistrationScreen({
    super.key,
    required this.adminRepository,
    required this.onRegistrationComplete,
    this.onNavigateToLogin,
    this.logoAssetPath,
  });

  final AdminRepository adminRepository;
  final ValueChanged<AdminRegistrationResult> onRegistrationComplete;
  final VoidCallback? onNavigateToLogin;
  final String? logoAssetPath;

  @override
  State<AdminRegistrationScreen> createState() =>
      _AdminRegistrationScreenState();
}

class _AdminRegistrationScreenState extends State<AdminRegistrationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  CountryMobileRule _selectedCountry = CountryMobileRule.supported.first;
  PasswordEvaluation _passwordEvaluation =
      AuthValidators.evaluatePassword('');
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _isCheckingAdmin = true;
  bool _isAdminAlreadyCreated = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _checkExistingAdmin();
  }

  Future<void> _checkExistingAdmin() async {
    try {
      final bool exists = await widget.adminRepository.hasAdmin();
      if (!mounted) return;
      setState(() {
        _isAdminAlreadyCreated = exists;
        _isCheckingAdmin = false;
      });
    } on AdminAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isCheckingAdmin = false);
      MmFeedback.showError(context, e.message);
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting || _isAdminAlreadyCreated) return;

    final bool formValid = _formKey.currentState?.validate() ?? false;
    setState(() => _showTermsError = !_acceptedTerms);
    if (!formValid || !_acceptedTerms) return;

    setState(() => _isSubmitting = true);
    try {
      final AdminRegistrationResult result =
          await widget.adminRepository.registerFirstAdmin(
        RegisterAdminInput(
          fullName: _nameController.text,
          email: _emailController.text,
          countryCode: _selectedCountry.dialCode,
          mobileNumber: _mobileController.text,
          password: _passwordController.text,
          acceptedTerms: _acceptedTerms,
        ),
      );

      if (!mounted) return;
      // Clear password controllers immediately after hashing & saving.
      _passwordController.clear();
      _confirmPasswordController.clear();
      setState(() => _isAdminAlreadyCreated = true);

      await _showRecoveryCodeDialog(result.oneTimeRecoveryCode);
      if (!mounted) return;
      MmFeedback.showSuccess(
        context,
        'Administrator account created securely on this device.',
      );
      widget.onRegistrationComplete(result);
    } on AdminAuthException catch (e) {
      if (!mounted) return;
      if (e.code == AdminAuthErrorCode.adminAlreadyExists) {
        setState(() => _isAdminAlreadyCreated = true);
      }
      MmFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      MmFeedback.showError(
        context,
        'Could not create the administrator account. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showRecoveryCodeDialog(String recoveryCode) async {
    bool acknowledged = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final MealMatrixColors colors = dialogContext.mealColors;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Save Your Recovery Code'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'MealMatrix stores your administrator account locally on '
                    'this device (not in a cloud account). Keep this one-time '
                    'code somewhere safe to reset your password offline.',
                    style: context.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colors.aubergineSurface,
                      borderRadius: AppRadius.borderMd,
                      border: Border.all(
                        color: AppColors.champagneGold.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            recoveryCode,
                            style: context.textTheme.titleMedium?.copyWith(
                              letterSpacing: 1.6,
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy recovery code',
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: recoveryCode),
                            );
                            MmFeedback.showInfo(
                              context,
                              'Recovery code copied.',
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  CheckboxListTile(
                    value: acknowledged,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (value) =>
                        setDialogState(() => acknowledged = value ?? false),
                    title: Text(
                      'I have saved this recovery code securely.',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed: acknowledged
                      ? () => Navigator.of(dialogContext).pop()
                      : null,
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showTermsSheet() {
    return showMmBottomSheet<void>(
      context: context,
      title: 'Terms & Privacy',
      subtitle: 'Offline-first local administrator account',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1. Local Storage',
            style: context.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Your MealMatrix administrator profile, family preferences and '
            'meal plans are stored locally on this device. This is not a '
            'cloud-synced account.',
            style: context.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '2. Password Security & Recovery',
            style: context.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Your password is stored only as a salted PBKDF2-HMAC-SHA256 hash. '
            'No email server is used; keep the one-time recovery code issued '
            'after registration to recover offline access.',
            style: context.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      body: SafeArea(
        child: _isCheckingAdmin
            ? const MmLoadingState(message: 'Checking account setup...')
            : MmResponsiveContainer(
                maxWidth: 560,
                child: _isAdminAlreadyCreated
                    ? MmEmptyState(
                        icon: Icons.admin_panel_settings_outlined,
                        title: 'Administrator Already Configured',
                        message:
                            'Initial admin setup is locked because an '
                            'administrator account already exists on this '
                            'device. Sign in to continue.',
                        actionLabel: widget.onNavigateToLogin != null
                            ? 'Back to Login'
                            : null,
                        onActionTap: widget.onNavigateToLogin,
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: AppSpacing.sm),
                              Center(
                                child: MmOfficialLogo(
                                  assetPath: widget.logoAssetPath ??
                                      MmOfficialLogo.defaultAssetPath,
                                  width: 78,
                                  height: 78,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'Create Admin Account',
                                textAlign: TextAlign.center,
                                style: context.textTheme.displaySmall,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'MealMatrix • Set up your primary family '
                                'administrator before planning.',
                                textAlign: TextAlign.center,
                                style: context.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // ── Honest Offline Notice ────────────────────
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: colors.goldContainer,
                                  borderRadius: AppRadius.borderMd,
                                  border: Border.all(
                                    color: AppColors.champagneGold
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 18,
                                      color: colors.goldOnSurfaceText,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        'Local offline account (not cloud). '
                                        'Passwords are stored hashed with a '
                                        'unique salt; you will receive a '
                                        'one-time recovery code next.',
                                        style: context.textTheme.bodySmall
                                            ?.copyWith(
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // ── Form Card ────────────────────────────────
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    MmTextField(
                                      label: 'Full Name',
                                      controller: _nameController,
                                      hintText: 'Enter administrator name',
                                      prefixIcon: Icons.person_outline_rounded,
                                      textInputAction: TextInputAction.next,
                                      validator:
                                          AuthValidators.validateFullName,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    MmTextField(
                                      label: 'Email Address',
                                      controller: _emailController,
                                      hintText: 'admin@example.com',
                                      prefixIcon: Icons.email_outlined,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      validator: AuthValidators.validateEmail,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    DropdownButtonFormField<CountryMobileRule>(
                                      initialValue: _selectedCountry,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Country Code',
                                        prefixIcon:
                                            Icon(Icons.public_rounded, size: 20),
                                      ),
                                      items: CountryMobileRule.supported
                                          .map(
                                            (rule) => DropdownMenuItem<
                                                CountryMobileRule>(
                                              value: rule,
                                              child: Text(
                                                rule.label,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(growable: false),
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(
                                          () => _selectedCountry = value,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    MmTextField(
                                      label: 'Mobile Number',
                                      controller: _mobileController,
                                      hintText:
                                          '${_selectedCountry.minDigits}-digit mobile number',
                                      prefixIcon:
                                          Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                      textInputAction: TextInputAction.next,
                                      validator: (value) =>
                                          AuthValidators.validateMobile(
                                        value,
                                        _selectedCountry,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    MmPasswordField(
                                      label: 'Password',
                                      controller: _passwordController,
                                      hintText: 'Create a strong password',
                                      textInputAction: TextInputAction.next,
                                      validator:
                                          AuthValidators.validatePassword,
                                      onChanged: (value) {
                                        setState(() {
                                          _passwordEvaluation = AuthValidators
                                              .evaluatePassword(value);
                                        });
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    PasswordStrengthMeter(
                                      evaluation: _passwordEvaluation,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    MmPasswordField(
                                      label: 'Confirm Password',
                                      controller: _confirmPasswordController,
                                      hintText: 'Re-enter your password',
                                      textInputAction: TextInputAction.done,
                                      validator: (value) =>
                                          AuthValidators
                                              .validateConfirmPassword(
                                        value,
                                        _passwordController.text,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Checkbox(
                                          value: _acceptedTerms,
                                          onChanged: (value) {
                                            setState(() {
                                              _acceptedTerms = value ?? false;
                                              if (_acceptedTerms) {
                                                _showTermsError = false;
                                              }
                                            });
                                          },
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding:
                                                const EdgeInsets.only(top: 11),
                                            child: Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  'I accept the ',
                                                  style: context
                                                      .textTheme.bodySmall
                                                      ?.copyWith(
                                                    color: colors.textPrimary,
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: _showTermsSheet,
                                                  child: Text(
                                                    'Terms & Local Privacy Notice',
                                                    style: context
                                                        .textTheme.labelMedium
                                                        ?.copyWith(
                                                      color: colors
                                                          .goldOnSurfaceText,
                                                      decoration: TextDecoration
                                                          .underline,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_showTermsError)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          left: AppSpacing.sm,
                                          bottom: AppSpacing.xs,
                                        ),
                                        child: Text(
                                          'Please accept the Terms and Conditions to continue.',
                                          style: context.textTheme.bodySmall
                                              ?.copyWith(
                                            color: context.colorScheme.error,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: AppSpacing.md),
                                    MmPrimaryButton(
                                      label: 'Create Account',
                                      icon: Icons.verified_user_outlined,
                                      isLoading: _isSubmitting,
                                      onPressed: _handleSubmit,
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.onNavigateToLogin != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Center(
                                  child: TextButton(
                                    onPressed: _isSubmitting
                                        ? null
                                        : widget.onNavigateToLogin,
                                    child: const Text('Back to Login'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
              ),
      ),
    );
  }
}
