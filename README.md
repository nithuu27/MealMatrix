# MealMatrix

**Tagline:** *Plan Together. Eat Better. Waste Less.*

Full-stack family meal planning application inside `Common-Template/`:
- **Frontend (`Source-Code/`):** Flutter + Dart (`com.mealmatrix`, Android & Flutter Web), Material 3 (`#39283F` Aubergine, `#D8D0C4` Warm Stone, `#C9A66B` Champagne Gold), English & Tamil localization, official logo verified (`assets/images/mealmatrix_logo.webp.png`).
- **Backend (`Backend/`):** Java 21 + Spring Boot 3.4 + Flyway + MySQL 8 + Spring Security + BCrypt + server-side revocable JWT sessions + strict family-level authorization isolation.
- **Cloud Guide:** [docs/CLOUD_DEPLOYMENT_GUIDE.md](docs/CLOUD_DEPLOYMENT_GUIDE.md)

---

## Run Backend Independently (Port `8080`)
```powershell
cd "C:\Users\nithy\Desktop\mobile application\Common-Template\Backend"
$env:DB_PASSWORD="<your_local_mysql_password>"
.\mvnw.cmd spring-boot:run
```
- API Health: `http://localhost:8080/api/health`
- DB Health:  `http://localhost:8080/api/health/db`
- Tests (isolated H2 MySQL mode): `.\mvnw.cmd clean test`

## Run Flutter Web Independently (Port `5500`)
```powershell
cd "C:\Users\nithy\Desktop\mobile application\Common-Template\Source-Code"
& "C:\src\flutter\bin\flutter.bat" run -d chrome --web-port=5500 `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://localhost:8080
```

## Run Flutter Android Emulator Independently
```powershell
& "C:\src\flutter\bin\flutter.bat" emulators --launch Medium_Phone_API_37.0
cd "C:\Users\nithy\Desktop\mobile application\Common-Template\Source-Code"
& "C:\src\flutter\bin\flutter.bat" run `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

## Build Production / Release APK (Global HTTPS Backend Required)
```powershell
cd "C:\Users\nithy\Desktop\mobile application\Common-Template\Source-Code"
& "C:\src\flutter\bin\flutter.bat" build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.yourdomain.com
```
Copy `build\app\outputs\flutter-apk\app-release.apk` → `..\apk\MealMatrix-1.0.0.apk`.

## Architecture & Security Notes
- Official logo verified byte-for-byte (`SHA-256: CFC9584C83ABBF7BB736A10FB97CCCA39590D90350850EAC980DD78D8AE9EC30`) across Splash, Onboarding, Login, Registration, Forgot Password, Dashboard, and About.
- `ApiConfig.fromEnvironment()` strictly enforces `https://` and blocks `localhost`/`10.0.2.2`/private LAN IPs in production.
- No passwords, JWT secrets, or `.env` files are committed to Git.
- See [Backend/README.md](Backend/README.md) for the complete REST API list and [docs/CLOUD_DEPLOYMENT_GUIDE.md](docs/CLOUD_DEPLOYMENT_GUIDE.md) for cloud hosting.
- **Note:** Currently `MealMatrixApp` still wires local in-memory repositories by default for standalone UI testing; full screen-by-screen swap to `MealMatrixApiClient` + live MySQL verification proceeds after configuring your local/cloud DB credentials.
