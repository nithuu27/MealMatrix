import 'package:flutter/material.dart';
import 'app/meal_matrix_app.dart';
import 'core/config/api_config.dart';
import 'core/database/persisted_local_structured_database.dart';
import 'core/database/repositories/entity_repositories.dart';
import 'core/network/meal_matrix_api_client.dart';
import 'core/network/network_status_service.dart';
import 'core/network/secure_token_store.dart';
import 'core/storage/shared_preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SharedPreferencesKeyValueStore kvStore =
      await SharedPreferencesKeyValueStore.create();
  final PersistedLocalStructuredDatabase persistedDb =
      PersistedLocalStructuredDatabase(store: kvStore);
  await persistedDb.open();

  final MealMatrixApiClient apiClient = MealMatrixApiClient(
    config: ApiConfig.fromEnvironment(),
    tokenStore: SecureTokenStore(),
  );

  runApp(
    MealMatrixApp(
      keyValueStore: kvStore,
      databaseService: MealMatrixDatabaseService(persistedDb),
      apiClient: apiClient,
      networkStatusService: NetworkStatusService(),
    ),
  );
}
