import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/network/meal_matrix_api_client.dart';
import '../../../core/network/network_status_service.dart';
import '../../../core/sync/sync_queue_service.dart';
import '../../../core/widgets/widgets.dart';
import 'cloud_account_sync_screen.dart';

/// Displays live network, Spring Boot REST API (`/api/health`), and MySQL
/// (`/api/health/db`) connectivity honestly without simulated status values.
class BackendConnectionStatusScreen extends StatefulWidget {
  const BackendConnectionStatusScreen({
    super.key,
    required this.apiClient,
    required this.networkStatusService,
    this.syncQueue,
  });

  final MealMatrixApiClient apiClient;
  final NetworkStatusService networkStatusService;
  final SyncQueueService? syncQueue;

  @override
  State<BackendConnectionStatusScreen> createState() =>
      _BackendConnectionStatusScreenState();
}

class _BackendConnectionStatusScreenState
    extends State<BackendConnectionStatusScreen> {
  bool _checking = false;
  bool? _hasNetwork;
  String? _apiStatus;
  String? _apiDetail;
  String? _dbStatus;
  String? _dbDetail;
  DateTime? _lastChecked;

  @override
  void initState() {
    super.initState();
    _checkNow();
  }

  Future<void> _checkNow() async {
    if (_checking) return;
    setState(() => _checking = true);

    bool networkOk = false;
    try {
      networkOk = await widget.networkStatusService.hasNetworkConnection();
    } catch (_) {
      networkOk = false;
    }

    String apiStatus = 'OFFLINE';
    String apiDetail = 'Could not reach Spring Boot backend.';
    try {
      final Map<String, dynamic> res = await widget.apiClient.checkApiHealth();
      apiStatus = (res['status'] as String?) ?? 'UNKNOWN';
      apiDetail = 'Service: ${res['service'] ?? 'mealmatrix-backend'}';
    } on ApiClientException catch (e) {
      apiStatus = e.kind == ApiErrorKind.timeout ? 'TIMEOUT' : 'UNREACHABLE';
      apiDetail = e.message;
    } catch (e) {
      apiStatus = 'ERROR';
      apiDetail = 'Unexpected connection check error.';
    }

    String dbStatus = 'UNKNOWN';
    String dbDetail = 'Database health check not completed.';
    try {
      final Map<String, dynamic> res =
          await widget.apiClient.checkDatabaseHealth();
      dbStatus = (res['status'] as String?) ?? 'UNKNOWN';
      dbDetail = 'Database: ${res['database'] ?? 'unknown'}';
    } on ApiClientException catch (e) {
      dbStatus = e.statusCode == 503 ? 'DOWN' : 'UNREACHABLE';
      dbDetail = e.message;
    } catch (_) {
      dbStatus = 'ERROR';
      dbDetail = 'Unable to verify database connectivity.';
    }

    if (!mounted) return;
    setState(() {
      _hasNetwork = networkOk;
      _apiStatus = apiStatus;
      _apiDetail = apiDetail;
      _dbStatus = dbStatus;
      _dbDetail = dbDetail;
      _lastChecked = DateTime.now();
      _checking = false;
    });
  }

  Widget _statusCard({
    required IconData icon,
    required String title,
    required String status,
    required String detail,
    required bool ok,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color tint = ok ? Colors.green.shade700 : scheme.error;
    return Card(
      child: ListTile(
        leading: Icon(icon, color: tint),
        title: Text(title),
        subtitle: Text(detail),
        trailing: Chip(
          label: Text(
            status,
            style: TextStyle(color: tint, fontWeight: FontWeight.w600),
          ),
          side: BorderSide(color: tint.withValues(alpha: 0.4)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool apiOk = _apiStatus == 'UP';
    final bool dbOk = _dbStatus == 'UP';

    return Scaffold(
      appBar: AppBar(title: const Text('Server & Database Status')),
      body: MmResponsiveContainer(
        maxWidth: 680,
        child: ListView(
          children: [
            Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Configured API Endpoint',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(widget.apiClient.config.baseUrl),
                    const SizedBox(height: 4),
                    Text(
                      'Environment: ${widget.apiClient.config.environment.name}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (_lastChecked != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Last checked: ${_lastChecked!.toLocal()}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _statusCard(
              icon: _hasNetwork == true
                  ? Icons.wifi_rounded
                  : Icons.wifi_off_rounded,
              title: 'Device Network',
              status: _hasNetwork == null
                  ? 'CHECKING'
                  : (_hasNetwork! ? 'ONLINE' : 'OFFLINE'),
              detail: _hasNetwork == true
                  ? 'Network interface reported available.'
                  : 'No active Wi-Fi or mobile data connection detected.',
              ok: _hasNetwork == true,
            ),
            const SizedBox(height: AppSpacing.xs),
            _statusCard(
              icon: Icons.cloud_outlined,
              title: 'Spring Boot REST API',
              status: _apiStatus ?? 'CHECKING',
              detail: _apiDetail ?? 'Probing /api/health...',
              ok: apiOk,
            ),
            const SizedBox(height: AppSpacing.xs),
            _statusCard(
              icon: Icons.storage_outlined,
              title: 'MySQL Database',
              status: _dbStatus ?? 'CHECKING',
              detail: _dbDetail ?? 'Probing /api/health/db...',
              ok: dbOk,
            ),
            const SizedBox(height: AppSpacing.md),
            const Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Text(
                  'Honesty notice: Screen data currently saves to persistent '
                  'local device storage. Full cloud/MySQL sync across devices '
                  'requires a running Spring Boot server connected to MySQL '
                  'and server-backed repository synchronization.',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            MmPrimaryButton(
              label: _checking ? 'Checking...' : 'Check Server Connection',
              icon: Icons.refresh_rounded,
              onPressed: _checking ? null : _checkNow,
            ),
            if (widget.syncQueue != null) ...[
              const SizedBox(height: AppSpacing.sm),
              MmSecondaryButton(
                label: 'Cloud Account & Shared Family Sync',
                icon: Icons.sync_rounded,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CloudAccountSyncScreen(
                      apiClient: widget.apiClient,
                      syncQueue: widget.syncQueue!,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
