import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/database/backup_service.dart';
import '../core/database/database_schema.dart';
import '../core/database/local_structured_database.dart';
import '../core/database/meal_matrix_entities.dart';
import '../core/database/repositories/entity_repositories.dart';
import '../core/localization/app_strings.dart';
import '../core/network/meal_matrix_api_client.dart';
import '../core/network/network_status_service.dart';
import '../core/network/secure_token_store.dart';
import '../core/storage/key_value_store.dart';
import '../core/sync/sync_queue_service.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/widgets/widgets.dart';
import '../features/auth/data/local_admin_repository.dart';
import '../features/auth/data/local_session_store.dart';
import '../features/auth/domain/admin_account.dart';
import '../features/auth/domain/admin_auth_service.dart';
import '../features/auth/domain/admin_repository.dart';
import '../features/auth/presentation/admin_login_screen.dart';
import '../features/auth/presentation/admin_registration_screen.dart';
import '../features/auth/presentation/auth_guard.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/budget/data/budget_service.dart';
import '../features/budget/presentation/budget_dashboard_screen.dart';
import '../features/cooking/presentation/cooking_assistant_screen.dart';
import '../features/dashboard/domain/dashboard_summary.dart';
import '../features/dashboard/presentation/admin_dashboard_screen.dart';
import '../features/engagement/data/notification_center_service.dart';
import '../features/engagement/presentation/engagement_screens.dart';
import '../features/family/data/family_management_service.dart';
import '../features/family/presentation/family_dashboard_screen.dart';
import '../features/festivals/data/festival_fasting_service.dart';
import '../features/festivals/presentation/festivals_screen.dart';
import '../features/nutrition/presentation/nutrition_dashboard_screen.dart';
import '../features/onboarding/data/onboarding_preferences.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/planner/data/weekly_planner_service.dart';
import '../features/planner/domain/rule_based_meal_generator.dart';
import '../features/planner/presentation/meal_generator_screen.dart';
import '../features/planner/presentation/weekly_planner_screen.dart';
import '../features/recipes/data/recipe_management_service.dart';
import '../features/recipes/presentation/recipe_library_screen.dart';
import '../features/settings/presentation/backend_connection_status_screen.dart';
import '../features/settings/presentation/settings_and_profile_screens.dart';
import '../features/shopping/domain/shopping_list_service.dart';
import '../features/shopping/presentation/shopping_list_screen.dart';
import '../features/waste/data/leftover_service.dart';
import '../features/waste/presentation/food_waste_screen.dart';
import 'navigation/mm_navigation_shell.dart';

enum _AppRoute { splash, onboarding, register, login, forgotPassword, home }

/// Fully integrated root MealMatrix application connecting all modules across
/// Stages 5–24 against shared repositories, authentication and design system.
///
/// Production startup in `main.dart` injects persistent
/// [SharedPreferencesKeyValueStore] and [PersistedLocalStructuredDatabase] so
/// local data survives app restarts on both Android and Flutter Web, along
/// with [MealMatrixApiClient] configured via `ApiConfig.fromEnvironment()`.
/// Unit tests may omit dependencies to fall back cleanly to in-memory stores.
class MealMatrixApp extends StatefulWidget {
  const MealMatrixApp({
    super.key,
    this.keyValueStore,
    this.databaseService,
    this.apiClient,
    this.networkStatusService,
    this.logoAssetPath,
  });

  final KeyValueStore? keyValueStore;
  final MealMatrixDatabaseService? databaseService;
  final MealMatrixApiClient? apiClient;
  final NetworkStatusService? networkStatusService;
  final String? logoAssetPath;

  @override
  State<MealMatrixApp> createState() => _MealMatrixAppState();
}

class _MealMatrixAppState extends State<MealMatrixApp> {
  final ThemeController _themeController = ThemeController();
  final LocaleController _localeController = LocaleController();
  final ValueNotifier<int> _refreshTicker = ValueNotifier<int>(0);
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  late final KeyValueStore _kvStore;
  late final MealMatrixDatabaseService _db;
  late final MealMatrixApiClient _apiClient;
  late final bool _ownsApiClient;
  late final NetworkStatusService _networkStatusService;
  late final SyncQueueService _syncQueue;
  late final OnboardingPreferences _onboardingPrefs;
  late final AdminRepository _adminRepo;
  late final AdminAuthService _authService;
  late final FamilyManagementService _familyService;
  late final RecipeManagementService _recipeService;
  late final WeeklyPlannerService _plannerService;
  late final FestivalFastingService _festivalService;
  late final ShoppingListService _shoppingService;
  late final BudgetService _budgetService;
  late final LeftoverService _leftoverService;
  late final NotificationCenterService _notificationService;
  late final MealMatrixBackupService _backupService;
  late final DashboardDataLoader _dashboardLoader;

  _AppRoute _route = _AppRoute.splash;
  AdminAccount? _activeAdmin;
  Family? _activeFamily;
  WeeklyPlan? _activePlan;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _kvStore = widget.keyValueStore ?? InMemoryKeyValueStore();
    if (widget.databaseService != null) {
      _db = widget.databaseService!;
    } else {
      final LocalStructuredDatabase memDb = LocalStructuredDatabase();
      memDb.open();
      _db = MealMatrixDatabaseService(memDb);
    }
    _ownsApiClient = widget.apiClient == null;
    _apiClient = widget.apiClient ??
        MealMatrixApiClient(
          config: ApiConfig.fromEnvironment(),
          tokenStore: SecureTokenStore(),
        );
    _networkStatusService =
        widget.networkStatusService ?? NetworkStatusService();
    _syncQueue = SyncQueueService(_kvStore);
    _onboardingPrefs = OnboardingPreferences(_kvStore);
    _adminRepo = LocalAdminRepository(store: _kvStore);
    _authService = AdminAuthService(
      adminRepository: _adminRepo,
      sessionStore: LocalAdminSessionStore(_kvStore),
    );
    _familyService = FamilyManagementService(_db);
    _recipeService = RecipeManagementService(_db);
    _plannerService = WeeklyPlannerService(_db);
    _festivalService = FestivalFastingService(_db);
    _shoppingService = ShoppingListService(_db);
    _budgetService = BudgetService(_db);
    _leftoverService = LeftoverService(_db);
    _notificationService = NotificationCenterService(_db);
    _backupService = MealMatrixBackupService(_db.driver);
    _dashboardLoader = DashboardDataLoader(_db);
  }

  void _bumpRefresh() => _refreshTicker.value++;

  Future<void> _hydrateSessionContext(AdminSession session) async {
    final AdminAccount? admin = await _adminRepo.findById(session.adminId);
    if (admin == null) {
      if (!mounted) return;
      setState(() {
        _activeAdmin = null;
        _route = _AppRoute.login;
      });
      return;
    }
    // Mirror the authenticated admin record (salted hashes only) into the
    // structured database so `families.admin_id -> admins.id` FK passes when
    // creating or updating a family locally.
    final Map<String, Object?>? existingAdminRow =
        await _db.driver.findById(MealMatrixSchema.admins, admin.id);
    if (existingAdminRow == null) {
      await _db.driver.insert(MealMatrixSchema.admins, admin.toJson());
    } else {
      await _db.driver.update(MealMatrixSchema.admins, admin.id, admin.toJson());
    }
    final Family? family = await _familyService.getPrimaryFamily(admin.id);
    WeeklyPlan? plan;
    if (family != null) {
      plan = await _plannerService.getOrCreateWeeklyPlan(
        familyId: family.id,
        weekDate: DateTime.now(),
      );
    }
    if (!mounted) return;
    setState(() {
      _activeAdmin = admin;
      _activeFamily = family;
      _activePlan = plan;
      _route = _AppRoute.home;
    });
  }

  Future<void> _reloadFamilyAndPlan() async {
    final AdminAccount? admin = _activeAdmin;
    if (admin == null) return;
    final Family? fam = await _familyService.getPrimaryFamily(admin.id);
    WeeklyPlan? plan;
    if (fam != null) {
      plan = await _plannerService.getOrCreateWeeklyPlan(
        familyId: fam.id,
        weekDate: DateTime.now(),
      );
    }
    if (!mounted) return;
    setState(() {
      _activeFamily = fam;
      _activePlan = plan;
    });
    _bumpRefresh();
  }

  void _push(Widget page) {
    _navKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _openGenerator(WeeklyPlan plan) async {
    final Family? fam = _activeFamily;
    if (fam == null) return;
    final List<Recipe> recipes = await _db.recipes.list();
    final Map<String, List<Ingredient>> ingMap = <String, List<Ingredient>>{};
    for (final Recipe r in recipes) {
      final List<RecipeIngredient> links =
          await _db.recipeIngredients.findByField('recipe_id', r.id);
      final List<Ingredient> ings = <Ingredient>[];
      for (final RecipeIngredient l in links) {
        final Ingredient? ing = await _db.ingredients.getById(l.ingredientId);
        if (ing != null) ings.add(ing);
      }
      ingMap[r.id] = ings;
    }
    final List<FamilyMember> members =
        await _db.members.findByField('family_id', fam.id);
    final List<Allergy> allergies = <Allergy>[];
    final List<FoodPreference> prefs = <FoodPreference>[];
    for (final FamilyMember m in members) {
      allergies.addAll(await _db.allergies.findByField('member_id', m.id));
      prefs.addAll(await _db.preferences.findByField('member_id', m.id));
    }
    final List<MealHistory> history =
        await _db.mealHistory.findByField('family_id', fam.id);
    final List<Meal> existingMeals =
        await _db.meals.findByField('weekly_plan_id', plan.id);

    _push(
      MealGeneratorScreen(
        plan: plan,
        plannerService: _plannerService,
        generator: const RuleBasedMealGenerator(),
        recipes: recipes,
        ingredientsByRecipeId: ingMap,
        members: members,
        familyAllergies: allergies,
        familyPreferences: prefs,
        recentHistory: history,
        existingMealCount: existingMeals.length,
        onSaved: () {
          _navKey.currentState?.pop();
          _bumpRefresh();
        },
      ),
    );
  }

  Widget _buildHomeShell() {
    final AdminAccount? admin = _activeAdmin;
    if (admin == null) {
      return const Scaffold(body: MmLoadingState(message: 'Loading session...'));
    }

    final Family? family = _activeFamily;
    final WeeklyPlan? plan = _activePlan;

    void openSettings() => _push(
          SettingsScreen(
            admin: admin,
            adminRepository: _adminRepo,
            authService: _authService,
            backupService: _backupService,
            onLoggedOut: () {
              _navKey.currentState?.popUntil((r) => r.isFirst);
              setState(() {
                _activeAdmin = null;
                _route = _AppRoute.login;
              });
            },
            onOpenNotifications: () =>
                _push(NotificationsScreen(service: _notificationService)),
            onOpenFestivals: family == null
                ? null
                : () => _push(
                      FestivalsAndFastingScreen(
                        familyId: family.id,
                        service: _festivalService,
                      ),
                    ),
            onOpenWaste: family == null
                ? null
                : () => _push(
                      FoodWasteScreen(
                        familyId: family.id,
                        service: _leftoverService,
                      ),
                    ),
            onOpenFavorites: family == null
                ? null
                : () => _push(
                      FavoritesScreen(familyId: family.id, db: _db),
                    ),
            onOpenHistory: family == null
                ? null
                : () => _push(
                      MealHistoryScreen(familyId: family.id, db: _db),
                    ),
            onOpenServerStatus: () => _push(
              BackendConnectionStatusScreen(
                apiClient: _apiClient,
                networkStatusService: _networkStatusService,
                syncQueue: _syncQueue,
              ),
            ),
          ),
        );

    final DashboardNavigationCallbacks callbacks = DashboardNavigationCallbacks(
      onOpenPlanner: () => setState(() => _tabIndex = 1),
      onOpenPlannerDay: (_) => setState(() => _tabIndex = 1),
      onOpenShopping: () => setState(() => _tabIndex = 2),
      onOpenCooking: () => setState(() => _tabIndex = 3),
      onOpenFamily: () => setState(() => _tabIndex = 4),
      onOpenNutrition: () async {
        final List<Meal> meals = plan == null
            ? const <Meal>[]
            : await _db.meals.findByField('weekly_plan_id', plan.id);
        final List<Recipe> recipes = await _db.recipes.list();
        _push(
          NutritionDashboardScreen(
            weekMeals: meals,
            recipesById: <String, Recipe>{for (final r in recipes) r.id: r},
          ),
        );
      },
      onOpenBudget: () {
        if (family == null) {
          setState(() => _tabIndex = 4);
          return;
        }
        _push(
          BudgetDashboardScreen(
            familyId: family.id,
            service: _budgetService,
            currencyCode: family.currencyCode,
            onChanged: _bumpRefresh,
          ),
        );
      },
      onOpenAddRecipe: () => _push(
        RecipeEditorScreen(
          recipeService: _recipeService,
          onSaved: (_) {
            _navKey.currentState?.pop();
            _bumpRefresh();
          },
        ),
      ),
      onOpenProfile: () => _push(
        AdminProfileScreen(
          admin: admin,
          adminRepository: _adminRepo,
          authService: _authService,
          onLoggedOut: () {
            _navKey.currentState?.popUntil((r) => r.isFirst);
            setState(() {
              _activeAdmin = null;
              _route = _AppRoute.login;
            });
          },
        ),
      ),
      onOpenNotifications: () =>
          _push(NotificationsScreen(service: _notificationService)),
      onOpenSettings: openSettings,
    );

    final List<Widget> pages = <Widget>[
      AdminDashboardScreen(
        admin: admin,
        dataLoader: _dashboardLoader,
        callbacks: callbacks,
        logoAssetPath: widget.logoAssetPath,
        notificationCount: _notificationService.listActive().length,
        refreshNotifier: _refreshTicker,
      ),
      family == null
          ? Scaffold(
              appBar: AppBar(title: const Text('Weekly Planner')),
              body: MmEmptyState(
                icon: Icons.groups_outlined,
                title: 'Create Your Family First',
                message: 'Set up your household before planning weekly meals.',
                actionLabel: 'Go to Family',
                onActionTap: () => setState(() => _tabIndex = 4),
              ),
            )
          : WeeklyPlannerScreen(
              familyId: family.id,
              plannerService: _plannerService,
              recipeService: _recipeService,
              defaultServings: family.defaultServings,
              onOpenAutoGenerator: _openGenerator,
              onPlanChanged: _bumpRefresh,
            ),
      plan == null
          ? Scaffold(
              appBar: AppBar(title: const Text('Shopping List')),
              body: MmEmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Create a Family & Plan First',
                message:
                    'Add your family to automatically generate a combined '
                    'weekly shopping list.',
                actionLabel: 'Go to Family',
                onActionTap: () => setState(() => _tabIndex = 4),
              ),
            )
          : ShoppingListScreen(
              weeklyPlanId: plan.id,
              db: _db,
              service: _shoppingService,
              currencyCode: family?.currencyCode ?? 'INR',
              onChanged: _bumpRefresh,
            ),
      CookingDashboardScreen(
        recipeService: _recipeService,
        familyId: family?.id,
        defaultServings: family?.defaultServings ?? 4,
      ),
      FamilyDashboardScreen(
        adminId: admin.id,
        familyService: _familyService,
        onFamilyChanged: _reloadFamilyAndPlan,
      ),
    ];

    return MmNavigationShell(
      currentIndex: _tabIndex,
      onDestinationSelected: (i) => setState(() => _tabIndex = i),
      pages: pages,
    );
  }

  Widget _buildActiveScreen() {
    switch (_route) {
      case _AppRoute.splash:
        return SplashScreen(
          onboardingPreferences: _onboardingPrefs,
          adminRepository: _adminRepo,
          authService: _authService,
          logoAssetPath: widget.logoAssetPath,
          onResolved: (destination) async {
            if (destination == StartupDestination.dashboard) {
              final AdminSession? s = await _authService.restoreActiveSession();
              if (s != null) {
                await _hydrateSessionContext(s);
                return;
              }
            }
            if (!mounted) return;
            setState(() {
              _route = switch (destination) {
                StartupDestination.onboarding => _AppRoute.onboarding,
                StartupDestination.adminRegistration => _AppRoute.register,
                StartupDestination.adminLogin => _AppRoute.login,
                StartupDestination.dashboard => _AppRoute.login,
              };
            });
          },
        );
      case _AppRoute.onboarding:
        return OnboardingScreen(
          onboardingPreferences: _onboardingPrefs,
          logoAssetPath: widget.logoAssetPath,
          onFinished: () async {
            final bool hasAdmin = await _adminRepo.hasAdmin();
            if (!mounted) return;
            setState(() {
              _route = hasAdmin ? _AppRoute.login : _AppRoute.register;
            });
          },
        );
      case _AppRoute.register:
        return AdminRegistrationScreen(
          adminRepository: _adminRepo,
          logoAssetPath: widget.logoAssetPath,
          onRegistrationComplete: (_) =>
              setState(() => _route = _AppRoute.login),
          onNavigateToLogin: () => setState(() => _route = _AppRoute.login),
        );
      case _AppRoute.login:
        return AdminLoginScreen(
          authService: _authService,
          adminRepository: _adminRepo,
          logoAssetPath: widget.logoAssetPath,
          onLoginSuccess: _hydrateSessionContext,
          onForgotPassword: () =>
              setState(() => _route = _AppRoute.forgotPassword),
          onCreateAccount: () => setState(() => _route = _AppRoute.register),
        );
      case _AppRoute.forgotPassword:
        return ForgotPasswordScreen(
          authService: _authService,
          onResetSuccess: () => setState(() => _route = _AppRoute.login),
          onBackToLogin: () => setState(() => _route = _AppRoute.login),
        );
      case _AppRoute.home:
        return MmAuthGuard(
          authService: _authService,
          onUnauthenticated: () => setState(() => _route = _AppRoute.login),
          builder: (context, _) => _buildHomeShell(),
        );
    }
  }

  @override
  void dispose() {
    if (_ownsApiClient) {
      _apiClient.close();
    }
    _refreshTicker.dispose();
    _themeController.dispose();
    _localeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: _themeController,
      child: LocaleScope(
        controller: _localeController,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            _themeController,
            _localeController,
          ]),
          builder: (context, _) {
            return MaterialApp(
              navigatorKey: _navKey,
              title: 'MealMatrix',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: _themeController.themeMode,
              locale: _localeController.locale,
              home: _buildActiveScreen(),
            );
          },
        ),
      ),
    );
  }
}
