# MealMatrix — Stage 4: Two-Device End-to-End Family Synchronization Test Plan

> **Precondition:** Complete Stage 1 (`Backend\scripts\setup-local-mysql.ps1`) so Spring Boot is connected to the live `MySQL80` service (`GET /api/health/db` returns `"database": "MySQL"`). Never use H2 as proof of live MySQL synchronization.

## Test Setup
- **Backend:** Running on PC port `8080` (`SPRING_PROFILES_ACTIVE=dev` against `MySQL80`).
- **Phone 1 (Admin):** Android emulator (`API_BASE_URL=http://10.0.2.2:8080`) or physical phone on same Wi-Fi (`API_BASE_URL=http://<PC-LAN-IP>:8080`).
- **Phone 2 (Member):** Second Android device/emulator on the same network (or external mobile data once Stage 6 HTTPS backend is deployed).

> **Important:** `localhost`, `10.0.2.2`, and LAN IPs are for local testing only — never claim global internet availability with them.

## Step-by-Step Checklist
1. Open **Settings → Server & Database Status** on both phones and confirm `ONLINE`, API `UP`, and MySQL `UP`.
2. Open **Cloud Account & Shared Family Sync** on Phone 1 → Register / Sign In → **Create Shared Family** → copy `MM-XXXX-XXXX` join code.
3. On Phone 2 → Register a second account → **Join Family by Code** → verify both phones show the same family ID & server summary.
4. On Phone 1 → add member preferences / allergies / weekly meal plan / shopping item / budget / expense / festival / leftover.
5. On Phone 2 → refresh and verify all server records appear accurately.
6. Test outsider account (Phone 3 or curl with third JWT) → verify `403 Forbidden` on `/api/families/{familyId}/*`.
7. Test logout on Phone 2 → verify old JWT receives `403` on `/api/auth/me`.
8. Restart Spring Boot (`Ctrl+C` and re-run) + restart both apps → confirm all MySQL records persist.
9. Disable network temporarily on Phone 2 → verify honest `OFFLINE` / queued mutation behavior (`Pending Offline Mutations` count persists across restart).
10. Reconnect network → confirm sync completes without discarding edits.
11. Verify all 7 logo screens render without overflow at phone width (`390×844` or smaller).

## Stage 5 — Release Signing Key Setup (Do NOT Commit Keys!)
Generate a private Android upload keystore locally (outside the repo or in gitignored `android/`):
```powershell
keytool -genkey -v -keystore C:\secure\mealmatrix-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias mealmatrix
```
Then create gitignored `Source-Code/android/key.properties` with `storePassword`, `keyPassword`, `keyAlias`, `storeFile`, and configure `signingConfigs.create("release")` in `android/app/build.gradle.kts` before building the final signed production APK (`--dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://...`).

## Stage 6 — Cloud Hosting Options Comparison (No Account Created Yet)
| Option | Spring Boot Host | Managed MySQL 8 | HTTPS / TLS | Private DB Net | Typical Free/Entry Tier | Notes |
|---|---|---|---|---|---|---|
| **Railway** | Docker container (`Backend/Dockerfile`) | Built-in MySQL plugin | Auto HTTPS | Private internal URL | Trial / usage-based (~$5/mo+) | Simplest Java + MySQL private network |
| **Render + Aiven MySQL** | Docker Web Service | Aiven Free/Entry MySQL | Auto HTTPS | SSL required + IP allowlist | Free tier sleeps on Render; Aiven free MySQL limited | Good low-cost prototype option |
| **Google Cloud Run + Cloud SQL** | Container (`Backend/Dockerfile`) | Cloud SQL MySQL 8 | Auto HTTPS | VPC / Cloud SQL Connector | Pay-as-you-go (free tier limits) | Production-grade, automated backups, India regions (`asia-south1`) |
| **Azure Container Apps + MySQL Flex** | Container | Azure Database for MySQL | Auto HTTPS | VNet private endpoint | Student/trial credits or paid | Strong enterprise & backup controls |
