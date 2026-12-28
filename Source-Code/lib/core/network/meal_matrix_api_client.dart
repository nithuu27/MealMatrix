import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'secure_token_store.dart';

enum ApiErrorKind {
  offline,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  serverError,
  badResponse,
}

class ApiClientException implements Exception {
  const ApiClientException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() =>
      'ApiClientException(${kind.name}, status: $statusCode): $message';
}

/// Centralized REST JSON client connecting MealMatrix Flutter to Spring Boot.
///
/// - Uses build-time [ApiConfig] (strict HTTPS required in production).
/// - Attaches Bearer JWT from [TokenStore].
/// - Maps network/timeout/HTTP errors cleanly without fake fallbacks.
class MealMatrixApiClient {
  MealMatrixApiClient({
    required this.config,
    required this.tokenStore,
    http.Client? httpClient,
    this.onUnauthorized,
  }) : _client = httpClient ?? http.Client();

  final ApiConfig config;
  final TokenStore tokenStore;
  final http.Client _client;
  final Future<void> Function()? onUnauthorized;

  Future<Map<String, String>> _headers({bool includeAuth = true}) async {
    final Map<String, String> headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (includeAuth) {
      final String? token = await tokenStore.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    bool includeAuth = true,
  }) async {
    final Uri uri = config.resolve(path);
    final Map<String, String> headers =
        await _headers(includeAuth: includeAuth);
    final http.Response response;
    try {
      final String? encoded = body == null ? null : jsonEncode(body);
      response = await switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'POST' => _client.post(uri, headers: headers, body: encoded),
        'PUT' => _client.put(uri, headers: headers, body: encoded),
        'PATCH' => _client.patch(uri, headers: headers, body: encoded),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => throw ArgumentError('Unsupported HTTP method: $method'),
      }
          .timeout(config.requestTimeout);
    } on TimeoutException {
      throw const ApiClientException(
        kind: ApiErrorKind.timeout,
        message: 'Server timed out. Check your internet connection and retry.',
      );
    } on http.ClientException {
      throw const ApiClientException(
        kind: ApiErrorKind.offline,
        message: 'Cannot reach MealMatrix server. Check your internet connection.',
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw ApiClientException(
          kind: ApiErrorKind.badResponse,
          message: 'Received an unexpected response from the server.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final String serverMessage = decoded is Map<String, dynamic> &&
            decoded['message'] is String
        ? decoded['message'] as String
        : 'Request failed (${response.statusCode}).';

    final ApiErrorKind kind = switch (response.statusCode) {
      400 => ApiErrorKind.validation,
      401 => ApiErrorKind.unauthorized,
      403 => ApiErrorKind.forbidden,
      404 || 410 => ApiErrorKind.notFound,
      409 => ApiErrorKind.conflict,
      _ => response.statusCode >= 500
          ? ApiErrorKind.serverError
          : ApiErrorKind.badResponse,
    };

    if (kind == ApiErrorKind.unauthorized && includeAuth) {
      await tokenStore.clearToken();
      await onUnauthorized?.call();
    }

    throw ApiClientException(
      kind: kind,
      message: serverMessage,
      statusCode: response.statusCode,
    );
  }

  // ── Health ───────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> checkApiHealth() async =>
      (await _send('GET', '/api/health', includeAuth: false))
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> checkDatabaseHealth() async =>
      (await _send('GET', '/api/health/db', includeAuth: false))
          as Map<String, dynamic>;

  // ── Authentication ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> registerAdmin({
    required String fullName,
    required String email,
    required String countryCode,
    required String mobileNumber,
    required String password,
  }) async {
    final Map<String, dynamic> data =
        (await _send('POST', '/api/auth/register-admin', includeAuth: false, body: {
      'fullName': fullName,
      'email': email,
      'countryCode': countryCode,
      'mobileNumber': mobileNumber,
      'password': password,
    })) as Map<String, dynamic>;
    await tokenStore.saveToken(data['token'] as String);
    return data;
  }

  Future<Map<String, dynamic>> registerMember({
    required String fullName,
    required String email,
    required String countryCode,
    required String mobileNumber,
    required String password,
  }) async {
    final Map<String, dynamic> data =
        (await _send('POST', '/api/auth/register', includeAuth: false, body: {
      'fullName': fullName,
      'email': email,
      'countryCode': countryCode,
      'mobileNumber': mobileNumber,
      'password': password,
    })) as Map<String, dynamic>;
    await tokenStore.saveToken(data['token'] as String);
    return data;
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) async {
    final Map<String, dynamic> data =
        (await _send('POST', '/api/auth/login', includeAuth: false, body: {
      'identifier': identifier,
      'password': password,
      'rememberMe': rememberMe,
    })) as Map<String, dynamic>;
    await tokenStore.saveToken(data['token'] as String);
    return data;
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout');
    } finally {
      await tokenStore.clearToken();
    }
  }

  Future<Map<String, dynamic>> me() async =>
      (await _send('GET', '/api/auth/me')) as Map<String, dynamic>;

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async =>
      (await _send('POST', '/api/auth/change-password', body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      })) as Map<String, dynamic>;

  Future<Map<String, dynamic>> forgotPasswordInfo() async =>
      (await _send('GET', '/api/auth/forgot-password-info', includeAuth: false))
          as Map<String, dynamic>;

  // ── Family & Join Code ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> createFamily({
    required String name,
    String? description,
    int expectedMembers = 4,
    String? region,
    String currencyCode = 'INR',
  }) async =>
      (await _send('POST', '/api/families', body: {
        'name': name,
        'description': description,
        'expectedMembers': expectedMembers,
        'region': region,
        'currencyCode': currencyCode,
      })) as Map<String, dynamic>;

  Future<List<dynamic>> myFamilies() async =>
      (await _send('GET', '/api/families/me')) as List<dynamic>;

  Future<Map<String, dynamic>> joinFamilyByCode({
    required String code,
    required String displayName,
    String relationship = 'Member',
  }) async =>
      (await _send('POST', '/api/families/join', body: {
        'code': code,
        'displayName': displayName,
        'relationship': relationship,
      })) as Map<String, dynamic>;

  Future<Map<String, dynamic>> rotateJoinCode(
    String familyId, {
    int validDays = 30,
  }) async =>
      (await _send(
        'POST',
        '/api/families/$familyId/join-code?validDays=$validDays',
      )) as Map<String, dynamic>;

  Future<Map<String, dynamic>> revokeJoinCodes(String familyId) async =>
      (await _send('DELETE', '/api/families/$familyId/join-code'))
          as Map<String, dynamic>;

  Future<List<dynamic>> listFamilyMembers(String familyId) async =>
      (await _send('GET', '/api/families/$familyId/members')) as List<dynamic>;

  Future<Map<String, dynamic>> saveFamilyMember(
    String familyId,
    Map<String, Object?> payload,
  ) async =>
      (await _send('POST', '/api/families/$familyId/members', body: payload))
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> deleteFamilyMember(
    String familyId,
    String memberId,
  ) async =>
      (await _send('DELETE', '/api/families/$familyId/members/$memberId'))
          as Map<String, dynamic>;

  // ── Family-Scoped Resources ──────────────────────────────────────────────
  Future<List<dynamic>> getFamilyList(String familyId, String resource) async =>
      (await _send('GET', '/api/families/$familyId/$resource')) as List<dynamic>;

  Future<Map<String, dynamic>> postFamilyItem(
    String familyId,
    String resource,
    Map<String, Object?> payload,
  ) async =>
      (await _send('POST', '/api/families/$familyId/$resource', body: payload))
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> deleteRecipe(
    String familyId,
    String recipeId,
  ) async =>
      (await _send('DELETE', '/api/families/$familyId/recipes/$recipeId'))
          as Map<String, dynamic>;

  Future<List<dynamic>> getWeeklyPlanMeals(
    String familyId,
    String planId,
  ) async =>
      (await _send('GET', '/api/families/$familyId/weekly-plans/$planId/meals'))
          as List<dynamic>;

  Future<Map<String, dynamic>> upsertWeeklyPlanMeal(
    String familyId,
    String planId,
    Map<String, Object?> payload,
  ) async =>
      (await _send(
        'POST',
        '/api/families/$familyId/weekly-plans/$planId/meals',
        body: payload,
      )) as Map<String, dynamic>;

  Future<List<dynamic>> getWeeklyPlanShopping(
    String familyId,
    String planId,
  ) async =>
      (await _send(
        'GET',
        '/api/families/$familyId/weekly-plans/$planId/shopping',
      )) as List<dynamic>;

  Future<Map<String, dynamic>> saveShoppingItem(
    String familyId,
    String planId,
    Map<String, Object?> payload,
  ) async =>
      (await _send(
        'POST',
        '/api/families/$familyId/weekly-plans/$planId/shopping',
        body: payload,
      )) as Map<String, dynamic>;

  Future<List<dynamic>> myNotifications() async =>
      (await _send('GET', '/api/notifications')) as List<dynamic>;

  Future<Map<String, dynamic>> markNotificationRead(String id) async =>
      (await _send('POST', '/api/notifications/$id/read'))
          as Map<String, dynamic>;

  // ── Dashboard, Nutrition, Favorites & Settings (Stage 3 / V2) ────────────
  Future<Map<String, dynamic>> getDashboardSummary(String familyId) async =>
      (await _send('GET', '/api/families/$familyId/dashboard/summary'))
          as Map<String, dynamic>;

  Future<Map<String, dynamic>> getWeeklyNutritionSummary(
    String familyId,
    String planId,
  ) async =>
      (await _send(
        'GET',
        '/api/families/$familyId/weekly-plans/$planId/nutrition',
      )) as Map<String, dynamic>;

  Future<List<dynamic>> listFavorites(String familyId) async =>
      (await _send('GET', '/api/families/$familyId/favorites')) as List<dynamic>;

  Future<Map<String, dynamic>> setFavorite(
    String familyId,
    String recipeId, {
    required bool favorite,
  }) async =>
      (await _send(
        'POST',
        '/api/families/$familyId/favorites/$recipeId?favorite=$favorite',
      )) as Map<String, dynamic>;

  Future<Map<String, dynamic>> getSettings() async =>
      (await _send('GET', '/api/settings')) as Map<String, dynamic>;

  Future<Map<String, dynamic>> updateSettings({
    String? languageCode,
    String? themeMode,
    bool? notificationsEnabled,
  }) async =>
      (await _send('PUT', '/api/settings', body: {
        if (languageCode != null) 'languageCode': languageCode,
        if (themeMode != null) 'themeMode': themeMode,
        if (notificationsEnabled != null)
          'notificationsEnabled': notificationsEnabled,
      })) as Map<String, dynamic>;

  Future<Map<String, dynamic>> deleteMeal(
    String familyId,
    String planId,
    String mealId,
  ) async =>
      (await _send(
        'DELETE',
        '/api/families/$familyId/weekly-plans/$planId/meals/$mealId',
      )) as Map<String, dynamic>;

  Future<Map<String, dynamic>> deleteShoppingItem(
    String familyId,
    String planId,
    String itemId,
  ) async =>
      (await _send(
        'DELETE',
        '/api/families/$familyId/weekly-plans/$planId/shopping/$itemId',
      )) as Map<String, dynamic>;

  Future<Map<String, dynamic>> deleteFamilyItem(
    String familyId,
    String resource,
    String id,
  ) async =>
      (await _send('DELETE', '/api/families/$familyId/$resource/$id'))
          as Map<String, dynamic>;

  void close() => _client.close();
}
