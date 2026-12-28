import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Monitors Wi-Fi, mobile data and offline state transitions honestly.
class NetworkStatusService {
  NetworkStatusService([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> hasNetworkConnection() async {
    final List<ConnectivityResult> results =
        await _connectivity.checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  Stream<bool> get onConnectivityChanged => _connectivity.onConnectivityChanged
      .map((results) => results.any((r) => r != ConnectivityResult.none))
      .distinct();
}
