import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mealmatrix/core/config/api_config.dart';
import 'package:mealmatrix/core/network/meal_matrix_api_client.dart';
import 'package:mealmatrix/core/network/secure_token_store.dart';

class _FakeTokenStore implements TokenStore {
  String? _token;
  @override
  Future<void> clearToken() async => _token = null;
  @override
  Future<String?> readToken() async => _token;
  @override
  Future<void> saveToken(String token) async => _token = token;
}

void main() {
  group('ApiConfig environment safety', () {
    test('rejects HTTP and local/private hosts in production', () {
      expect(
        () => const ApiConfig(
          environment: AppEnvironment.production,
          baseUrl: 'http://api.mealmatrix.app',
        ).validate(),
        throwsStateError,
      );
      expect(
        () => const ApiConfig(
          environment: AppEnvironment.production,
          baseUrl: 'https://localhost:8080',
        ).validate(),
        throwsStateError,
      );
      expect(
        () => const ApiConfig(
          environment: AppEnvironment.production,
          baseUrl: 'https://10.0.2.2:8080',
        ).validate(),
        throwsStateError,
      );
      expect(
        () => const ApiConfig(
          environment: AppEnvironment.production,
          baseUrl: 'https://192.168.1.50:8080',
        ).validate(),
        throwsStateError,
      );
      // Valid public HTTPS URL passes.
      const ApiConfig(
        environment: AppEnvironment.production,
        baseUrl: 'https://api.mealmatrix.app',
      ).validate();
    });
  });

  group('MealMatrixApiClient', () {
    test('attaches Bearer token, handles login, health, and 401 clearing',
        () async {
      final _FakeTokenStore tokens = _FakeTokenStore();
      bool unauthorizedCalled = false;
      String? capturedAuthHeader;

      final MockClient mock = MockClient((http.Request req) async {
        capturedAuthHeader = req.headers['Authorization'];
        if (req.url.path == '/api/health') {
          return http.Response(jsonEncode({'status': 'UP'}), 200);
        }
        if (req.url.path == '/api/auth/login') {
          return http.Response(jsonEncode({'token': 'jwt-123'}), 200);
        }
        if (req.url.path == '/api/auth/me') {
          return http.Response(jsonEncode({'message': 'Expired'}), 401);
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
        onUnauthorized: () async => unauthorizedCalled = true,
      );

      final Map<String, dynamic> health = await client.checkApiHealth();
      expect(health['status'], 'UP');

      await client.login(identifier: 'a@b.com', password: 'Password#1');
      expect(await tokens.readToken(), 'jwt-123');

      await expectLater(
        () => client.me(),
        throwsA(isA<ApiClientException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        )),
      );
      expect(capturedAuthHeader, 'Bearer jwt-123');
      expect(unauthorizedCalled, isTrue);
      expect(await tokens.readToken(), isNull);
    });

    test('maps 503 DB down, 409 conflict, offline error, and extended endpoints',
        () async {
      final _FakeTokenStore tokens = _FakeTokenStore();
      await tokens.saveToken('jwt-active');

      final MockClient mock = MockClient((http.Request req) async {
        if (req.url.path == '/api/health/db') {
          return http.Response(
            jsonEncode({'status': 'DOWN', 'message': 'MySQL unreachable'}),
            503,
          );
        }
        if (req.url.path == '/api/auth/forgot-password-info') {
          return http.Response(
            jsonEncode({'emailProviderConfigured': false}),
            200,
          );
        }
        if (req.url.path == '/api/families/f1/join-code' &&
            req.method == 'POST') {
          return http.Response(jsonEncode({'joinCode': 'MM-1234-ABCD'}), 200);
        }
        if (req.url.path == '/api/families/f1/members') {
          return http.Response(
            jsonEncode([
              {'id': 'm1', 'displayName': 'Priya'}
            ]),
            200,
          );
        }
        if (req.url.path == '/api/families/f1/recipes/r1' &&
            req.method == 'DELETE') {
          return http.Response(
            jsonEncode({'message': 'Recipe is assigned to a weekly plan.'}),
            409,
          );
        }
        if (req.url.path == '/api/notifications') {
          return http.Response(jsonEncode([]), 200);
        }
        throw http.ClientException('Network unreachable');
      });

      final MealMatrixApiClient client = MealMatrixApiClient(
        config: const ApiConfig(
          environment: AppEnvironment.development,
          baseUrl: 'http://localhost:8080',
        ),
        tokenStore: tokens,
        httpClient: mock,
      );

      await expectLater(
        () => client.checkDatabaseHealth(),
        throwsA(isA<ApiClientException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.serverError)
            .having((e) => e.statusCode, 'statusCode', 503)),
      );

      final Map<String, dynamic> info = await client.forgotPasswordInfo();
      expect(info['emailProviderConfigured'], isFalse);

      final Map<String, dynamic> code = await client.rotateJoinCode('f1');
      expect(code['joinCode'], 'MM-1234-ABCD');

      final List<dynamic> members = await client.listFamilyMembers('f1');
      expect(members, hasLength(1));

      await expectLater(
        () => client.deleteRecipe('f1', 'r1'),
        throwsA(isA<ApiClientException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.conflict)),
      );

      expect(await client.myNotifications(), isEmpty);

      await expectLater(
        () => client.myFamilies(),
        throwsA(isA<ApiClientException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.offline)),
      );
    });
  });
}
