import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/app/meal_matrix_app.dart';
import 'package:mealmatrix/core/database/backup_service.dart';
import 'package:mealmatrix/core/database/local_structured_database.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/core/localization/app_strings.dart';
import 'package:mealmatrix/core/security/password_hasher.dart';
import 'package:mealmatrix/core/storage/key_value_store.dart';
import 'package:mealmatrix/core/theme/app_theme.dart';
import 'package:mealmatrix/core/theme/theme_controller.dart';
import 'package:mealmatrix/core/widgets/mm_official_logo.dart';
import 'package:mealmatrix/features/auth/data/local_admin_repository.dart';
import 'package:mealmatrix/features/auth/data/local_session_store.dart';
import 'package:mealmatrix/features/auth/domain/admin_account.dart';
import 'package:mealmatrix/features/auth/domain/admin_auth_service.dart';
import 'package:mealmatrix/features/auth/presentation/admin_login_screen.dart';
import 'package:mealmatrix/features/auth/presentation/admin_registration_screen.dart';
import 'package:mealmatrix/features/auth/presentation/forgot_password_screen.dart';
import 'package:mealmatrix/features/dashboard/domain/dashboard_summary.dart';
import 'package:mealmatrix/features/dashboard/presentation/admin_dashboard_screen.dart';
import 'package:mealmatrix/features/onboarding/data/onboarding_preferences.dart';
import 'package:mealmatrix/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mealmatrix/features/settings/presentation/settings_and_profile_screens.dart';

Widget _wrapWithAppTheme(Widget child) {
  final ThemeController themeCtrl = ThemeController(initialMode: ThemeMode.light);
  final LocaleController localeCtrl = LocaleController();
  return ThemeScope(
    controller: themeCtrl,
    child: LocaleScope(
      controller: localeCtrl,
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: child,
      ),
    ),
  );
}

void main() {
  testWidgets('MmOfficialLogo loads official asset with BoxFit.contain',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: MmOfficialLogo(width: 100, height: 80),
          ),
        ),
      ),
    );
    await tester.pump();

    final Finder imageFinder = find.byType(Image);
    expect(imageFinder, findsOneWidget);
    final Image imageWidget = tester.widget<Image>(imageFinder);
    expect(imageWidget.fit, BoxFit.contain);
    expect(imageWidget.image, isA<AssetImage>());
    final AssetImage assetImage = imageWidget.image as AssetImage;
    expect(assetImage.assetName, MmOfficialLogo.defaultAssetPath);

    final SizedBox box = tester.widget<SizedBox>(
      find.ancestor(of: imageFinder, matching: find.byType(SizedBox)).first,
    );
    expect(box.width, 100);
    expect(box.height, 80);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
  });

  testWidgets(
      'MmOfficialLogo handles missing asset gracefully without fallback logo',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: MmOfficialLogo(
              assetPath: 'assets/images/does_not_exist.png',
              width: 64,
              height: 64,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('All 7 screens display MmOfficialLogo with no errors on phone width',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final InMemoryKeyValueStore store = InMemoryKeyValueStore();
    final Pbkdf2PasswordHasher hasher = Pbkdf2PasswordHasher(iterations: 1000);
    final LocalAdminRepository repo =
        LocalAdminRepository(store: store, passwordHasher: hasher);
    final AdminAuthService auth = AdminAuthService(
      adminRepository: repo,
      sessionStore: LocalAdminSessionStore(store),
      passwordHasher: hasher,
    );
    final LocalStructuredDatabase memDb = LocalStructuredDatabase();
    await memDb.open();
    final MealMatrixDatabaseService db = MealMatrixDatabaseService(memDb);

    // 1. Splash
    await tester.pumpWidget(const MealMatrixApp());
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // 2. Onboarding
    await tester.pumpWidget(
      _wrapWithAppTheme(
        OnboardingScreen(
          onboardingPreferences: OnboardingPreferences(store),
          onFinished: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    // 3. Registration
    await tester.pumpWidget(
      _wrapWithAppTheme(
        AdminRegistrationScreen(
          adminRepository: repo,
          onRegistrationComplete: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    // 4. Login
    await tester.pumpWidget(
      _wrapWithAppTheme(
        AdminLoginScreen(
          authService: auth,
          adminRepository: repo,
          onLoginSuccess: (_) {},
          onForgotPassword: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    // 5. Forgot Password
    await tester.pumpWidget(
      _wrapWithAppTheme(
        ForgotPasswordScreen(
          authService: auth,
          onResetSuccess: () {},
          onBackToLogin: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    const AdminAccount sampleAdmin = AdminAccount(
      id: 'admin-1',
      fullName: 'Priya Raman',
      email: 'priya@mealmatrix.app',
      countryCode: '+91',
      mobileNumber: '9876543210',
      passwordHash: 'hash',
      passwordSalt: 'salt',
      hashIterations: 1000,
      recoveryCodeHash: 'rhash',
      recoveryCodeSalt: 'rsalt',
      acceptedTermsAtIso: '2026-12-27T00:00:00Z',
      createdAtIso: '2026-12-27T00:00:00Z',
      updatedAtIso: '2026-12-27T00:00:00Z',
    );

    // 6. Dashboard
    await tester.pumpWidget(
      _wrapWithAppTheme(
        AdminDashboardScreen(
          admin: sampleAdmin,
          dataLoader: DashboardDataLoader(db),
          callbacks: DashboardNavigationCallbacks(
            onOpenPlanner: () {},
            onOpenPlannerDay: (_) {},
            onOpenShopping: () {},
            onOpenCooking: () {},
            onOpenFamily: () {},
            onOpenNutrition: () {},
            onOpenBudget: () {},
            onOpenAddRecipe: () {},
            onOpenProfile: () {},
            onOpenNotifications: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);

    // 7. Settings -> About MealMatrix tile
    await tester.pumpWidget(
      _wrapWithAppTheme(
        SettingsScreen(
          admin: sampleAdmin,
          adminRepository: repo,
          authService: auth,
          backupService: MealMatrixBackupService(memDb),
          onLoggedOut: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('About MealMatrix'), 200);
    expect(find.byType(MmOfficialLogo), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
