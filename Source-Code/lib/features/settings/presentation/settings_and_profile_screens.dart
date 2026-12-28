import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/backup_service.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/security/password_hasher.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/domain/admin_account.dart';
import '../../auth/domain/admin_auth_service.dart';
import '../../auth/domain/admin_repository.dart';
import '../../auth/domain/auth_validators.dart';
import '../../auth/presentation/auth_guard.dart';

/// Complete Settings screen with live English/Tamil language switch,
/// Light/Dark/System theme selector, Profile, Backup & Restore, About & Privacy.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.admin,
    required this.adminRepository,
    required this.authService,
    required this.backupService,
    required this.onLoggedOut,
    this.onOpenNotifications,
    this.onOpenFestivals,
    this.onOpenWaste,
    this.onOpenFavorites,
    this.onOpenHistory,
    this.onOpenServerStatus,
  });

  final AdminAccount admin;
  final AdminRepository adminRepository;
  final AdminAuthService authService;
  final MealMatrixBackupService backupService;
  final VoidCallback onLoggedOut;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenFestivals;
  final VoidCallback? onOpenWaste;
  final VoidCallback? onOpenFavorites;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenServerStatus;

  @override
  Widget build(BuildContext context) {
    final LocaleController localeCtrl = LocaleScope.of(context);
    final ThemeController themeCtrl = ThemeScope.of(context);
    final AppStrings s = localeCtrl.strings;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: MmResponsiveContainer(
        maxWidth: 720,
        child: ListView(
          children: [
            // Language (English / Tamil)
            Card(
              child: ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(s.languageLabel),
                subtitle: Text(
                  localeCtrl.language == AppLanguage.ta ? 'தமிழ்' : 'English',
                ),
                trailing: SegmentedButton<AppLanguage>(
                  segments: const <ButtonSegment<AppLanguage>>[
                    ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                    ButtonSegment(value: AppLanguage.ta, label: Text('தமிழ்')),
                  ],
                  selected: <AppLanguage>{localeCtrl.language},
                  onSelectionChanged: (set) => localeCtrl.setLanguage(set.first),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            // Theme selector
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.themeLabel, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    SegmentedButton<ThemeMode>(
                      segments: <ButtonSegment<ThemeMode>>[
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(s.themeSystem),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(s.themeLight),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(s.themeDark),
                        ),
                      ],
                      selected: <ThemeMode>{themeCtrl.themeMode},
                      onSelectionChanged: (set) => themeCtrl.setThemeMode(set.first),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Admin profile
            Card(
              child: ListTile(
                leading: MmProfileAvatar(name: admin.fullName, size: 38),
                title: Text(s.adminProfileLabel),
                subtitle: Text(admin.fullName),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdminProfileScreen(
                      admin: admin,
                      adminRepository: adminRepository,
                      authService: authService,
                      onLoggedOut: onLoggedOut,
                    ),
                  ),
                ),
              ),
            ),
            if (onOpenNotifications != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(s.notificationsLabel),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenNotifications,
                ),
              ),
            if (onOpenFestivals != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.celebration_outlined),
                  title: const Text('Festivals & Fasting'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenFestivals,
                ),
              ),
            if (onOpenWaste != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.eco_outlined),
                  title: const Text('Food Waste & Leftovers'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenWaste,
                ),
              ),
            if (onOpenFavorites != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.favorite_outline_rounded),
                  title: const Text('Favorites'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenFavorites,
                ),
              ),
            if (onOpenHistory != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Meal History'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenHistory,
                ),
              ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: Text(s.backupRestoreLabel),
                subtitle: const Text('Local versioned JSON export & import'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BackupRestoreScreen(
                      backupService: backupService,
                    ),
                  ),
                ),
              ),
            ),
            if (onOpenServerStatus != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Server & Database Status'),
                  subtitle: const Text('Check live Spring Boot API & MySQL health'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenServerStatus,
                ),
              ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(s.privacyLabel),
                subtitle: const Text(
                  'Persistent local storage + configurable REST backend. '
                  'No covert keystroke logging.',
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const MmOfficialLogo(width: 40, height: 40),
                title: Text(s.aboutLabel),
                subtitle: Text('${s.appName} • ${s.tagline}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const MmOfficialLogo(width: 96, height: 96),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          s.appName,
                          style: Theme.of(dialogCtx).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.tagline,
                          textAlign: TextAlign.center,
                          style: Theme.of(dialogCtx).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Version 1.0.0',
                          style: Theme.of(dialogCtx).textTheme.labelSmall,
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            MmSecondaryButton(
              label: s.logout,
              icon: Icons.logout_rounded,
              onPressed: () => confirmAndLogout(
                context: context,
                authService: authService,
                onLoggedOut: onLoggedOut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Admin Profile screen allowing name edit, secure password rotation & logout.
class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({
    super.key,
    required this.admin,
    required this.adminRepository,
    required this.authService,
    required this.onLoggedOut,
  });

  final AdminAccount admin;
  final AdminRepository adminRepository;
  final AdminAuthService authService;
  final VoidCallback onLoggedOut;

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.admin.fullName);
  final TextEditingController _currentPwdCtrl = TextEditingController();
  final TextEditingController _newPwdCtrl = TextEditingController();
  final Pbkdf2PasswordHasher _hasher = Pbkdf2PasswordHasher();

  Future<void> _saveName() async {
    final String? err = AuthValidators.validateFullName(_nameCtrl.text);
    if (err != null) {
      MmFeedback.showError(context, err);
      return;
    }
    await widget.adminRepository.updateAccount(
      AdminAccount(
        id: widget.admin.id,
        fullName: _nameCtrl.text.trim(),
        email: widget.admin.email,
        countryCode: widget.admin.countryCode,
        mobileNumber: widget.admin.mobileNumber,
        passwordHash: widget.admin.passwordHash,
        passwordSalt: widget.admin.passwordSalt,
        hashIterations: widget.admin.hashIterations,
        recoveryCodeHash: widget.admin.recoveryCodeHash,
        recoveryCodeSalt: widget.admin.recoveryCodeSalt,
        acceptedTermsAtIso: widget.admin.acceptedTermsAtIso,
        createdAtIso: widget.admin.createdAtIso,
        updatedAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    if (!mounted) return;
    MmFeedback.showSuccess(context, 'Profile name updated.');
  }

  Future<void> _changePassword() async {
    final bool verified = _hasher.verify(
      plainText: _currentPwdCtrl.text,
      hashBase64: widget.admin.passwordHash,
      saltBase64: widget.admin.passwordSalt,
      iterations: widget.admin.hashIterations,
    );
    if (!verified) {
      MmFeedback.showError(context, 'Current password is incorrect.');
      return;
    }
    final String? err = AuthValidators.validatePassword(_newPwdCtrl.text);
    if (err != null) {
      MmFeedback.showError(context, err);
      return;
    }
    final HashedSecret digest = _hasher.hash(_newPwdCtrl.text);
    await widget.adminRepository.updateAccount(
      AdminAccount(
        id: widget.admin.id,
        fullName: widget.admin.fullName,
        email: widget.admin.email,
        countryCode: widget.admin.countryCode,
        mobileNumber: widget.admin.mobileNumber,
        passwordHash: digest.hashBase64,
        passwordSalt: digest.saltBase64,
        hashIterations: digest.iterations,
        recoveryCodeHash: widget.admin.recoveryCodeHash,
        recoveryCodeSalt: widget.admin.recoveryCodeSalt,
        acceptedTermsAtIso: widget.admin.acceptedTermsAtIso,
        createdAtIso: widget.admin.createdAtIso,
        updatedAtIso: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    _currentPwdCtrl.clear();
    _newPwdCtrl.clear();
    if (!mounted) return;
    MmFeedback.showSuccess(context, 'Password updated securely.');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Profile')),
      body: MmResponsiveContainer(
        maxWidth: 560,
        child: ListView(
          children: [
            MmTextField(label: 'Display Name', controller: _nameCtrl),
            const SizedBox(height: AppSpacing.xs),
            MmPrimaryButton(label: 'Update Name', onPressed: _saveName),
            const SizedBox(height: AppSpacing.lg),
            const MmSectionHeading(title: 'Change Password'),
            const SizedBox(height: AppSpacing.xs),
            MmPasswordField(
              label: 'Current Password',
              controller: _currentPwdCtrl,
            ),
            const SizedBox(height: AppSpacing.sm),
            MmPasswordField(label: 'New Password', controller: _newPwdCtrl),
            const SizedBox(height: AppSpacing.sm),
            MmPrimaryButton(
              label: 'Update Password',
              onPressed: _changePassword,
            ),
            const SizedBox(height: AppSpacing.xl),
            MmSecondaryButton(
              label: 'Logout',
              icon: Icons.logout_rounded,
              onPressed: () => confirmAndLogout(
                context: context,
                authService: widget.authService,
                onLoggedOut: widget.onLoggedOut,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Local versioned JSON backup & validated restore screen (no fake cloud sync).
class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key, required this.backupService});

  final MealMatrixBackupService backupService;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final TextEditingController _jsonCtrl = TextEditingController();

  Future<void> _export() async {
    final String json = await widget.backupService.exportToJson();
    _jsonCtrl.text = json;
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    MmFeedback.showSuccess(
      context,
      'Local backup JSON generated and copied to clipboard.',
    );
  }

  Future<void> _import() async {
    final String raw = _jsonCtrl.text.trim();
    if (raw.isEmpty) return;
    try {
      final BackupValidationResult preview =
          widget.backupService.validateBackupJson(raw);
      final int totalRows =
          preview.tableRowCounts.values.fold<int>(0, (s, n) => s + n);
      final bool confirm = await showMmConfirmDialog(
        context: context,
        title: 'Restore Backup?',
        message:
            'Validated schema v${preview.schemaVersion} with $totalRows '
            'record(s). Existing local data will be replaced.',
        confirmLabel: 'Restore & Overwrite',
        isDestructive: true,
      );
      if (!confirm || !mounted) return;
      await widget.backupService.importFromJson(raw, confirmOverwrite: true);
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Backup restored successfully.');
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    }
  }

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: MmResponsiveContainer(
        maxWidth: 680,
        child: ListView(
          children: [
            const Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Text(
                  'Local backup only (not cloud sync). Exported JSON excludes '
                  'active session tokens and stores only salted password hashes.',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            MmPrimaryButton(
              label: 'Export Backup JSON',
              icon: Icons.download_rounded,
              onPressed: _export,
            ),
            const SizedBox(height: AppSpacing.md),
            MmTextField(
              label: 'Backup JSON (export preview / paste to restore)',
              controller: _jsonCtrl,
              maxLines: 8,
            ),
            const SizedBox(height: AppSpacing.sm),
            MmSecondaryButton(
              label: 'Validate & Restore Backup',
              icon: Icons.restore_rounded,
              onPressed: _import,
            ),
          ],
        ),
      ),
    );
  }
}
