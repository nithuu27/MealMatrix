import 'package:flutter/material.dart';
import '../../../core/widgets/mm_overlays.dart';
import '../../../core/widgets/mm_state_views.dart';
import '../domain/admin_auth_service.dart';
import '../domain/admin_repository.dart';

/// Protects authenticated MealMatrix screens against unauthorized access and
/// back-button bypass after logout.
class MmAuthGuard extends StatefulWidget {
  const MmAuthGuard({
    super.key,
    required this.authService,
    required this.onUnauthenticated,
    required this.builder,
  });

  final AdminAuthService authService;
  final VoidCallback onUnauthenticated;
  final Widget Function(BuildContext context, AdminSession session) builder;

  @override
  State<MmAuthGuard> createState() => _MmAuthGuardState();
}

class _MmAuthGuardState extends State<MmAuthGuard> {
  AdminSession? _session;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _verifySession();
  }

  Future<void> _verifySession() async {
    final AdminSession? active =
        await widget.authService.restoreActiveSession();
    if (!mounted) return;
    if (active == null) {
      setState(() {
        _session = null;
        _checking = false;
      });
      widget.onUnauthenticated();
      return;
    }
    setState(() {
      _session = active;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: MmLoadingState(message: 'Verifying session...'),
      );
    }

    final AdminSession? session = _session;
    if (session == null) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          body: MmEmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'Sign In Required',
            message: 'Please sign in as the administrator to view this screen.',
            actionLabel: 'Go to Login',
            onActionTap: widget.onUnauthenticated,
          ),
        ),
      );
    }

    return widget.builder(context, session);
  }
}

/// Shows a confirmation dialog, clears only the active session (preserving all
/// stored meal planning data), and invokes [onLoggedOut].
Future<void> confirmAndLogout({
  required BuildContext context,
  required AdminAuthService authService,
  required VoidCallback onLoggedOut,
}) async {
  final bool confirmed = await showMmConfirmDialog(
    context: context,
    title: 'Sign Out?',
    message:
        'You will need your administrator password to access MealMatrix again. '
        'All saved family plans and data will remain safe on this device.',
    confirmLabel: 'Logout',
    isDestructive: true,
  );
  if (!confirmed) return;

  await authService.logout();
  onLoggedOut();
}
