import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/network/meal_matrix_api_client.dart';
import '../../../core/sync/sync_queue_service.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/api_auth_service.dart';
import '../../family/data/api_family_service.dart';
import '../../sync/data/api_planning_repository.dart';

/// Connects the user directly to the real Spring Boot REST API for cloud
/// registration/login (BCrypt + JWT), shared family creation, join codes
/// (`MM-XXXX-XXXX`), pending offline sync queue status, and logout.
///
/// Never simulates success when the backend or MySQL is offline.
class CloudAccountSyncScreen extends StatefulWidget {
  const CloudAccountSyncScreen({
    super.key,
    required this.apiClient,
    required this.syncQueue,
  });

  final MealMatrixApiClient apiClient;
  final SyncQueueService syncQueue;

  @override
  State<CloudAccountSyncScreen> createState() => _CloudAccountSyncScreenState();
}

class _CloudAccountSyncScreenState extends State<CloudAccountSyncScreen> {
  late final ApiAuthService _auth = ApiAuthService(widget.apiClient);
  late final ApiFamilyService _family = ApiFamilyService(widget.apiClient);
  late final ApiPlanningRepository _planning =
      ApiPlanningRepository(widget.apiClient);

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _mobileCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _familyNameCtrl = TextEditingController();
  final TextEditingController _joinCodeCtrl = TextEditingController();

  bool _busy = false;
  bool _registerMode = false;
  ApiUserProfile? _user;
  List<Map<String, dynamic>> _families = const <Map<String, dynamic>>[];
  String? _latestJoinCode;
  int _pendingSyncCount = 0;
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final int pending = (await widget.syncQueue.listPending()).length;
      final ApiUserProfile? user = await _auth.restoreSession();
      List<Map<String, dynamic>> fams = const <Map<String, dynamic>>[];
      Map<String, dynamic>? summary;
      if (user != null) {
        fams = await _family.getMyFamilies();
        if (fams.isNotEmpty) {
          summary = await _planning.getDashboardSummary(fams.first['id'] as String);
        }
      }
      if (!mounted) return;
      setState(() {
        _pendingSyncCount = pending;
        _user = user;
        _families = fams;
        _summary = summary;
      });
    } on ApiClientException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitAuth() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final ApiUserProfile user = _registerMode
          ? await _auth.registerMember(
              fullName: _nameCtrl.text,
              email: _emailCtrl.text,
              mobileNumber: _mobileCtrl.text,
              password: _passwordCtrl.text,
            )
          : await _auth.login(
              identifier: _emailCtrl.text,
              password: _passwordCtrl.text,
              rememberMe: true,
            );
      final List<Map<String, dynamic>> fams = await _family.getMyFamilies();
      Map<String, dynamic>? summary;
      if (fams.isNotEmpty) {
        summary = await _planning.getDashboardSummary(fams.first['id'] as String);
      }
      if (!mounted) return;
      _passwordCtrl.clear();
      setState(() {
        _user = user;
        _families = fams;
        _summary = summary;
      });
      MmFeedback.showSuccess(
        context,
        _registerMode ? 'Account registered on server.' : 'Signed in.',
      );
    } on ApiClientException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createFamily() async {
    final String name = _familyNameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _busy = true);
    try {
      final Map<String, dynamic> res = await _family.createFamily(name: name);
      final String? code = res['joinCode'] as String?;
      _familyNameCtrl.clear();
      await _restore();
      if (!mounted) return;
      setState(() => _latestJoinCode = code);
      MmFeedback.showSuccess(context, 'Family created on server.');
    } on ApiClientException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinFamily() async {
    final String code = _joinCodeCtrl.text.trim();
    if (code.isEmpty || _user == null) return;
    setState(() => _busy = true);
    try {
      await _family.joinByCode(
        code: code,
        displayName: _user!.fullName,
      );
      _joinCodeCtrl.clear();
      await _restore();
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Joined shared family.');
    } on ApiClientException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rotateCode(String familyId) async {
    setState(() => _busy = true);
    try {
      final String code = await _family.rotateJoinCode(familyId);
      if (!mounted) return;
      setState(() => _latestJoinCode = code);
      MmFeedback.showSuccess(context, 'New join code generated.');
    } on ApiClientException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _busy = true);
    try {
      await _auth.logout();
      if (!mounted) return;
      setState(() {
        _user = null;
        _families = const <Map<String, dynamic>>[];
        _latestJoinCode = null;
        _summary = null;
      });
      MmFeedback.showSuccess(context, 'Session revoked & logged out.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _passwordCtrl.dispose();
    _familyNameCtrl.dispose();
    _joinCodeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ApiUserProfile? user = _user;

    return Scaffold(
      appBar: AppBar(title: const Text('Cloud Account & Family Sync')),
      body: MmResponsiveContainer(
        maxWidth: 640,
        child: ListView(
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.sync_outlined),
                title: Text('Pending Offline Mutations: $_pendingSyncCount'),
                subtitle: Text('Server: ${widget.apiClient.config.baseUrl}'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (user == null) ...[
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment(value: false, label: Text('Sign In')),
                  ButtonSegment(value: true, label: Text('Register')),
                ],
                selected: <bool>{_registerMode},
                onSelectionChanged: (s) => setState(() => _registerMode = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_registerMode) ...[
                MmTextField(label: 'Full Name', controller: _nameCtrl),
                const SizedBox(height: AppSpacing.xs),
                MmTextField(
                  label: 'Mobile Number',
                  controller: _mobileCtrl,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              MmTextField(
                label: _registerMode ? 'Email' : 'Email or Mobile',
                controller: _emailCtrl,
              ),
              const SizedBox(height: AppSpacing.xs),
              MmPasswordField(label: 'Password', controller: _passwordCtrl),
              const SizedBox(height: AppSpacing.md),
              MmPrimaryButton(
                label: _busy
                    ? 'Connecting...'
                    : (_registerMode ? 'Create Cloud Account' : 'Sign In'),
                onPressed: _busy ? null : _submitAuth,
              ),
            ] else ...[
              Card(
                child: ListTile(
                  leading: MmProfileAvatar(name: user.fullName, size: 40),
                  title: Text(user.fullName),
                  subtitle: Text('${user.email} • ${user.role}'),
                  trailing: TextButton(
                    onPressed: _busy ? null : _logout,
                    child: const Text('Logout'),
                  ),
                ),
              ),
              if (_summary != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Card(
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Text(
                      'Server Summary: ${_summary!['familyMembers']} member(s) • '
                      '${_summary!['recipeCount']} recipe(s) • '
                      '${_summary!['plannedMeals']} planned meal(s) • '
                      '${_summary!['shoppingPending']} pending shopping item(s)',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              const MmSectionHeading(title: 'My Shared Families'),
              for (final Map<String, dynamic> fam in _families)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.groups_rounded),
                    title: Text((fam['name'] as String?) ?? 'Family'),
                    subtitle: Text('ID: ${fam['id']}'),
                    trailing: TextButton(
                      onPressed: _busy
                          ? null
                          : () => _rotateCode(fam['id'] as String),
                      child: const Text('New Code'),
                    ),
                  ),
                ),
              if (_latestJoinCode != null && _latestJoinCode!.isNotEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.key_rounded),
                    title: const Text('Active Family Join Code'),
                    subtitle: SelectableText(_latestJoinCode!),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              MmTextField(
                label: 'New Family Name',
                controller: _familyNameCtrl,
              ),
              const SizedBox(height: AppSpacing.xs),
              MmPrimaryButton(
                label: 'Create Shared Family',
                onPressed: _busy ? null : _createFamily,
              ),
              const SizedBox(height: AppSpacing.md),
              MmTextField(
                label: 'Join Code (MM-XXXX-XXXX)',
                controller: _joinCodeCtrl,
              ),
              const SizedBox(height: AppSpacing.xs),
              MmSecondaryButton(
                label: 'Join Family by Code',
                onPressed: _busy ? null : _joinFamily,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
