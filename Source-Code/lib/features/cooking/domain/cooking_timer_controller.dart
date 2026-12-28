import 'dart:async';
import 'package:flutter/foundation.dart';

/// Lifecycle-safe countdown timer storing its UTC target completion timestamp
/// so navigating away or pausing the app never causes silent remaining-time drift.
class CookingTimerState {
  const CookingTimerState({
    required this.id,
    required this.label,
    required this.initialDuration,
    required this.pausedRemaining,
    this.endAtUtc,
    this.isRunning = false,
    this.isCompleted = false,
  });

  final String id;
  final String label;
  final Duration initialDuration;
  final Duration pausedRemaining;
  final DateTime? endAtUtc;
  final bool isRunning;
  final bool isCompleted;

  Duration remainingAt(DateTime nowUtc) {
    if (isCompleted) return Duration.zero;
    if (!isRunning || endAtUtc == null) return pausedRemaining;
    final Duration diff = endAtUtc!.difference(nowUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  String formattedRemaining(DateTime nowUtc) {
    final Duration r = remainingAt(nowUtc);
    final int mins = r.inMinutes;
    final int secs = r.inSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:'
        '${secs.toString().padLeft(2, '0')}';
  }
}

/// Manages one or more independent cooking countdown timers safely.
class CookingTimerController extends ChangeNotifier {
  CookingTimerController({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, CookingTimerState> _timers = <String, CookingTimerState>{};
  Timer? _ticker;

  List<CookingTimerState> get timers => _timers.values.toList(growable: false);

  CookingTimerState? getById(String id) => _timers[id];

  void ensureTimer({
    required String id,
    required String label,
    required Duration duration,
  }) {
    if (_timers.containsKey(id)) return;
    _timers[id] = CookingTimerState(
      id: id,
      label: label,
      initialDuration: duration,
      pausedRemaining: duration,
    );
  }

  void start(String id) {
    final CookingTimerState? current = _timers[id];
    if (current == null || current.isRunning) return;
    final Duration base =
        current.isCompleted ? current.initialDuration : current.pausedRemaining;
    if (base <= Duration.zero) return;

    _timers[id] = CookingTimerState(
      id: current.id,
      label: current.label,
      initialDuration: current.initialDuration,
      pausedRemaining: base,
      endAtUtc: _clock().toUtc().add(base),
      isRunning: true,
    );
    _ensureTicker();
    notifyListeners();
  }

  void pause(String id) {
    final CookingTimerState? current = _timers[id];
    if (current == null || !current.isRunning) return;
    final Duration rem = current.remainingAt(_clock().toUtc());
    _timers[id] = CookingTimerState(
      id: current.id,
      label: current.label,
      initialDuration: current.initialDuration,
      pausedRemaining: rem,
      isRunning: false,
      isCompleted: rem == Duration.zero,
    );
    _stopTickerIfIdle();
    notifyListeners();
  }

  void reset(String id) {
    final CookingTimerState? current = _timers[id];
    if (current == null) return;
    _timers[id] = CookingTimerState(
      id: current.id,
      label: current.label,
      initialDuration: current.initialDuration,
      pausedRemaining: current.initialDuration,
    );
    _stopTickerIfIdle();
    notifyListeners();
  }

  /// Recomputes running timers immediately after app resume or navigation.
  void sync() {
    final DateTime nowUtc = _clock().toUtc();
    bool changed = false;
    for (final String id in _timers.keys.toList()) {
      final CookingTimerState t = _timers[id]!;
      if (t.isRunning && t.remainingAt(nowUtc) == Duration.zero) {
        _timers[id] = CookingTimerState(
          id: t.id,
          label: t.label,
          initialDuration: t.initialDuration,
          pausedRemaining: Duration.zero,
          isRunning: false,
          isCompleted: true,
        );
        changed = true;
      }
    }
    _stopTickerIfIdle();
    if (changed || _ticker != null) {
      notifyListeners();
    }
  }

  void _ensureTicker() {
    _ticker ??= Timer.periodic(
      const Duration(seconds: 1),
      (_) => sync(),
    );
  }

  void _stopTickerIfIdle() {
    final bool anyRunning = _timers.values.any((t) => t.isRunning);
    if (!anyRunning) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
