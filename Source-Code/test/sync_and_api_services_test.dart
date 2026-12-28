import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mealmatrix/core/config/api_config.dart';
import 'package:mealmatrix/core/network/meal_matrix_api_client.dart';
import 'package:mealmatrix/core/network/secure_token_store.dart';
import 'package:mealmatrix/core/storage/key_value_store.dart';
import 'package:mealmatrix/core/sync/sync_queue_service.dart';
import 'package:mealmatrix/features/auth/data/api_auth_service.dart';
import 'package:mealmatrix/features/family/data/api_family_service.dart';
import 'package:mealmatrix/features/sync/data/api_planning_repository.dart';

class _MemTokenStore implements TokenStore {
  String? _token;
  @override
  Future<void> clearToken() async => _token = null;
  @override
  Future<String?> readToken() async => _token;
  @override
  Future<void> saveToken(String token) async => _token = token;
}

void main() {
  test('SyncQueueService persists pending ops and preserves queue on offline',
      () async {
    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final SyncQueueService queue1 = SyncQueueService(store);

    await queue1.enqueue(
      const PendingSyncOperation(
        id: 'op-1',
        method: 'POST',
        path: '/api/families/f1/expenses',
        payload: <String, Object?>{'amountMinor': 25000},
        createdAtIso: '2026-12-27T10:00:00Z',
      ),
    );
    await queue1.enqueue(
      const PendingSyncOperation(
        id: 'op-2',
        method: 'POST',
        path: '/api/families/f1/festivals',
        payload: <String, Object?>{'nameEn': 'Pongal'},
        createdAtIso: '2026-12-27T10:01:00Z',
      ),
    );

    // Reload fresh service instance from same store (simulates app restart).
    final SyncQueueService queue2 = SyncQueueService(store);
    expect(await queue2.listPending(), hasLength(2));

    // First op succeeds, second hits offline -> second stays queued!
    final SyncFlushResult res = await queue2.flush((op) async {
      if (op.id == 'op-2') {
        throw const ApiClientException(
          kind: ApiErrorKind.offline,
          message: 'Offline',
        );
      }
    });
    expect(res.syncedCount, 1);
    expect(res.remainingCount, 1);
    expect(res.stoppedOffline, isTrue);

    final List<PendingSyncOperation> remaining = await queue2.listPending();
    expect(remaining.single.id, 'op-2');
    expect(remaining.single.attempts, 1);
  });

  test('ApiAuthService, ApiFamilyService & ApiPlanningRepository wire REST APIs',
      () async {
    final _MemTokenStore tokens = _MemTokenStore();
    final MockClient mock = MockClient((http.Request req) async {
      switch ('${req.method} ${req.url.path}') {
        case 'POST /api/auth/login':
          return http.Response(
            jsonEncode({
              'token': 'jwt-1',
              'user': {
                'id': 'u1',
                'fullName': 'Priya',
                'email': 'priya@test.com',
                'countryCode': '+91',
                'mobileNumber': '9876543210',
                'role': 'ADMIN',
              }
            }),
            200,
          );
        case 'GET /api/auth/me':
          return http.Response(
            jsonEncode({
              'id': 'u1',
              'fullName': 'Priya',
              'email': 'priya@test.com',
              'countryCode': '+91',
              'mobileNumber': '9876543210',
              'role': 'ADMIN',
            }),
            200,
          );
        case 'POST /api/families/join':
          return http.Response(
            jsonEncode({
              'family': {'id': 'f1', 'name': 'Raman Family'}
            }),
            200,
          );
        case 'GET /api/families/f1/dashboard/summary':
          return http.Response(
            jsonEncode({'familyMembers': 3, 'recipeCount': 5}),
            200,
          );
        case 'GET /api/families/f1/weekly-plans/p1/nutrition':
          return http.Response(
            jsonEncode({'calories': 1850, 'proteinG': 62.5}),
            200,
          );
        case 'POST /api/families/f1/favorites/r1':
          return http.Response(
            jsonEncode({'id': 'r1', 'favorite': true}),
            200,
          );
        case 'PUT /api/settings':
          return http.Response(
            jsonEncode({'languageCode': 'ta', 'themeMode': 'dark'}),
            200,
          );
        case 'DELETE /api/families/f1/leftovers/l1':
          return http.Response(jsonEncode({'status': 'deleted'}), 200);
        case 'POST /api/auth/logout':
          return http.Response(jsonEncode({'status': 'logged_out'}), 200);
      }
      return http.Response('{}', 404);
    });

    final MealMatrixApiClient client = MealMatrixApiClient(
      config: const ApiConfig(
        environment: AppEnvironment.development,
        baseUrl: 'http://localhost:8080',
      ),
      tokenStore: tokens,
      httpClient: mock,
    );

    final ApiAuthService auth = ApiAuthService(client);
    final ApiUserProfile user =
        await auth.login(identifier: 'priya@test.com', password: 'Secret#1');
    expect(user.role, 'ADMIN');
    expect((await auth.restoreSession())?.id, 'u1');

    final ApiFamilyService fam = ApiFamilyService(client);
    final Map<String, dynamic> joined =
        await fam.joinByCode(code: 'mm-1234-abcd', displayName: 'Arun');
    expect((joined['family'] as Map<String, dynamic>)['id'], 'f1');

    final ApiPlanningRepository planning = ApiPlanningRepository(client);
    expect((await planning.getDashboardSummary('f1'))['recipeCount'], 5);
    expect(
      (await planning.getWeeklyNutrition('f1', 'p1'))['proteinG'],
      62.5,
    );
    expect((await planning.setFavorite('f1', 'r1', true))['favorite'], isTrue);
    expect(
      (await planning.updateSettings(languageCode: 'ta', themeMode: 'dark'))[
          'languageCode'],
      'ta',
    );
    await planning.deleteLeftover('f1', 'l1');

    await auth.logout();
    expect(await tokens.readToken(), isNull);
  });
}
