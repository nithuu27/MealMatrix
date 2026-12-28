# MealMatrix — Correct API & Build Configurations (Priority 5)

Android 9+ blocks cleartext `http://` traffic in release builds. MealMatrix keeps `android/app/src/main/AndroidManifest.xml` strict (HTTPS-only) and allows cleartext HTTP **only** in `android/app/src/debug/AndroidManifest.xml`.

| Target | Build Type | `APP_ENV` | `API_BASE_URL` | Notes |
|---|---|---|---|---|
| **Android Emulator** | `debug` (`flutter run` / `build apk --debug`) | `development` | `http://10.0.2.2:8080` | Emulator alias to PC `localhost:8080`; allowed by `debug/AndroidManifest.xml` |
| **Physical Phone (same Wi-Fi)** | `debug` (`flutter run` / `build apk --debug`) | `development` | `http://<PC-LAN-IP>:8080` | Allow TCP `8080` in Windows Firewall on private network only |
| **Flutter Web (local PC)** | `debug` or `release` | `development` | `http://localhost:8080` | Add Web origin to `CORS_ALLOWED_ORIGINS` |
| **Public Production APK** | **signed `release`** | `production` | `https://api.yourdomain.com` | `ApiConfig.validate()` rejects `http://`, `localhost`, `10.0.2.2`, and private LAN IPs |

## Exact Commands

### 1. Local Emulator Testing (HTTP allowed safely in debug only)
```powershell
Set-Location "C:\Users\nithy\Desktop\mobile application\Common-Template\Source-Code"
& "C:\src\flutter\bin\flutter.bat" run -d emulator-5554 `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

### 2. Physical Android Phone on Same Wi-Fi (Debug APK)
Replace `<PC-LAN-IP>` with your PC's Wi-Fi IPv4 (from `ipconfig`):
```powershell
& "C:\src\flutter\bin\flutter.bat" build apk --debug `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8080
```

### 3. Global Production Distribution (After Stage 6 HTTPS + Release Keystore)
1. Generate private upload keystore (keep OUTSIDE Git):
   ```powershell
   keytool -genkey -v -keystore C:\secure\mealmatrix-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias mealmatrix
   ```
2. Create gitignored `Source-Code/android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`).
3. Build production release APK:
   ```powershell
   & "C:\src\flutter\bin\flutter.bat" build apk --release `
     --dart-define=APP_ENV=production `
     --dart-define=API_BASE_URL=https://api.yourdomain.com
   ```
