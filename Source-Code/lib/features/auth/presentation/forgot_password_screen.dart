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
import '../domain/admin_auth_service.dart';
import '../domain/admin_repository.dart';
import '../domain/auth_validators.dart';
import 'widgets/password_strength_meter.dart';

/// Honest offline-first password recovery screen using the saved one-time
/// recovery code generated during initial administrator setup.
///
/// Never pretends to send emails or fake OTP messages.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authService,
    required this.onResetSuccess,
    required this.onBackToLogin,
    this.onConfirmResetAllData,
  });

  final AdminAuthService authService;
  final VoidCallback onResetSuccess;
  final VoidCallback onBackToLogin;

  /// Optional destructive fallback when both password and recovery code are lost.
  final Future<void> Function()? onConfirmResetAllData;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _recoveryCodeController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  PasswordEvaluation _passwordEvaluation =
      AuthValidators.evaluatePassword('');
  bool _isSubmitting = false;

  Future<void> _handleReset() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final RecoveryResetResult result =
          await widget.authService.resetPasswordWithRecovery(
        RecoveryResetInput(
          identifier: _identifierController.text,
          recoveryCode: _recoveryCodeController.text,
          newPassword: _newPasswordController.text,
        ),
      );
      if (!mounted) return;
      _recoveryCodeController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      await _showNewRecoveryCodeDialog(result.newOneTimeRecoveryCode);
      if (!mounted) return;
      MmFeedback.showSuccess(
        context,
        'Password reset complete. Sign in with your new password.',
      );
      widget.onResetSuccess();
    } on AdminAuthException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      MmFeedback.showError(
        context,
        'Could not reset password. Please check your details and try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showNewRecoveryCodeDialog(String newCode) async {
    bool saved = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final MealMatrixColors colors = dialogContext.mealColors;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('New Recovery Code'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Your previous recovery code has been invalidated. Save '
                    'this new one-time code safely for future offline resets.',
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
                            newCode,
                            style: context.textTheme.titleMedium?.copyWith(
                              letterSpacing: 1.6,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy new recovery code',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: newCode));
                            MmFeedback.showInfo(
                              context,
                              'New recovery code copied.',
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  CheckboxListTile(
                    value: saved,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (v) => setDialogState(() => saved = v ?? false),
                    title: Text(
                      'I have saved my new recovery code.',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed:
                      saved ? () => Navigator.of(dialogContext).pop() : null,
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleResetAllData() async {
    final Future<void> Function()? resetCallback = widget.onConfirmResetAllData;
    if (resetCallback == null) return;

    final bool firstConfirm = await showMmConfirmDialog(
      context: context,
      title: 'Reset All Local Data?',
      message:
          'Because MealMatrix stores accounts locally without an email server, '
          'losing both your password and recovery code requires clearing all '
          'local data on this device to start fresh.',
      confirmLabel: 'Continue',
      isDestructive: true,
    );
    if (!firstConfirm || !mounted) return;

    final bool secondConfirm = await showMmConfirmDialog(
      context: context,
      title: 'Final Confirmation',
      message:
          'This action permanently deletes the local administrator account and '
          'saved meal planning data on this device. This cannot be undone.',
      confirmLabel: 'Delete & Start Over',
      isDestructive: true,
    );
    if (!secondConfirm || !mounted) return;

    await resetCallback();
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _recoveryCodeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recover Password'),
        leading: IconButton(
          tooltip: 'Back to Login',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBackToLogin,
        ),
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 520,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: MmOfficialLogo(width: 72, height: 72),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.aubergineSurface,
                      borderRadius: AppRadius.borderMd,
                      border: Border.all(
                        color: AppColors.champagneGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: colors.goldOnSurfaceText,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Offline recovery only: MealMatrix does not use an '
                            'email server or OTP service. Enter your saved '
                            '12-character recovery code to set a new password.',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MmTextField(
                    label: 'Email or Mobile Number',
                    controller: _identifierController,
                    hintText: 'admin@example.com or 9876543210',
                    prefixIcon: Icons.person_outline_rounded,
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter your email or mobile number.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmTextField(
                    label: 'Recovery Code',
                    controller: _recoveryCodeController,
                    hintText: 'XXXX-XXXX-XXXX',
                    prefixIcon: Icons.key_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Enter your saved recovery code.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmPasswordField(
                    label: 'New Password',
                    controller: _newPasswordController,
                    hintText: 'Create a strong new password',
                    textInputAction: TextInputAction.next,
                    validator: AuthValidators.validatePassword,
                    onChanged: (value) {
                      setState(() {
                        _passwordEvaluation =
                            AuthValidators.evaluatePassword(value);
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  PasswordStrengthMeter(evaluation: _passwordEvaluation),
                  const SizedBox(height: AppSpacing.md),
                  MmPasswordField(
                    label: 'Confirm New Password',
                    controller: _confirmPasswordController,
                    hintText: 'Re-enter your new password',
                    textInputAction: TextInputAction.done,
                    validator: (value) =>
                        AuthValidators.validateConfirmPassword(
                      value,
                      _newPasswordController.text,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MmPrimaryButton(
                    label: 'Reset Password',
                    icon: Icons.lock_reset_rounded,
                    isLoading: _isSubmitting,
                    onPressed: _handleReset,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: TextButton(
                      onPressed: _isSubmitting ? null : widget.onBackToLogin,
                      child: const Text('Back to Login'),
                    ),
                  ),
                  if (widget.onConfirmResetAllData != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    const Divider(),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Lost your recovery code?',
                      style: context.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Without an external email server, resetting all local '
                      'data is the only safe way to regain access.',
                      style: context.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    MmSecondaryButton(
                      label: 'Reset Local App Data',
                      icon: Icons.delete_outline_rounded,
                      onPressed: _isSubmitting ? null : _handleResetAllData,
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
