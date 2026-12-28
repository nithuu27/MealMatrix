import 'package:flutter/foundation.dart';

/// Deployment environment for MealMatrix API communication.
enum AppEnvironment { development, staging, production }

/// Build-time configurable REST API endpoint configuration.
///
/// Configure via `--dart-define`:
/// - Web dev:     `--dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://localhost:8080`
/// - Emulator:    `--dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://10.0.2.2:8080`
/// - Physical LAN:`--dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8080`
/// - Production:  `--dart-define=APP_ENV=production  --dart-define=API_BASE_URL=https://api.yourdomain.com`
///
/// Production builds strictly reject non-HTTPS URLs, `localhost`, `10.0.2.2`,
/// and private LAN addresses so a release APK can never ship with a dev URL.
class ApiConfig {
  const ApiConfig({
    required this.environment,
    required this.baseUrl,
    this.requestTimeout = const Duration(seconds: 15),
  });

  final AppEnvironment environment;
  final String baseUrl;
  final Duration requestTimeout;

  static const String _definedEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');
  static const String _definedBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  /// Resolves runtime config from `--dart-define` values with safe dev defaults.
  factory ApiConfig.fromEnvironment() {
    final AppEnvironment env = switch (_definedEnv.toLowerCase()) {
      'production' || 'prod' => AppEnvironment.production,
      'staging' => AppEnvironment.staging,
      _ => AppEnvironment.development,
    };

    String url = _definedBaseUrl.trim();
    if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    if (url.isEmpty) {
      if (env == AppEnvironment.production) {
        throw StateError(
          'Production builds require --dart-define=API_BASE_URL=https://...',
        );
      }
      // Safe local development fallbacks only (never used in production).
      url = kIsWeb ? 'http://localhost:8080' : 'http://10.0.2.2:8080';
    }

    final ApiConfig config = ApiConfig(environment: env, baseUrl: url);
    config.validate();
    return config;
  }

  /// Validates that production URLs use HTTPS and never point to local hosts.
  void validate() {
    final Uri? uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw ArgumentError('Invalid API_BASE_URL: "$baseUrl"');
    }
    if (environment == AppEnvironment.production) {
      if (uri.scheme != 'https') {
        throw StateError(
          'Production API_BASE_URL must use HTTPS (got "$baseUrl").',
        );
      }
      if (_isLocalOrPrivateHost(uri.host)) {
        throw StateError(
          'Production API_BASE_URL must not target localhost, 10.0.2.2, or a '
          'private LAN address (got "${uri.host}").',
        );
      }
    }
  }

  Uri resolve(String path) {
    final String normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalizedPath');
  }

  static bool _isLocalOrPrivateHost(String host) {
    final String h = host.toLowerCase();
    if (h == 'localhost' || h == '127.0.0.1' || h == '10.0.2.2' || h == '::1') {
      return true;
    }
    if (h.startsWith('10.') || h.startsWith('192.168.')) return true;
    final RegExp rfc1918 = RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.');
    return rfc1918.hasMatch(h);
  }
}
