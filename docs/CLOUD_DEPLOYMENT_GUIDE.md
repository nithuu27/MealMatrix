# MealMatrix — Cloud Deployment & Global Internet Access Guide

> **Safety notice:** No paid hosting accounts have been created, and nothing has been deployed yet. Follow this guide when you are ready to publish MealMatrix for worldwide Wi-Fi and mobile-data access.

---

## Architecture for Worldwide Access

```text
Android APK (HTTPS) ─┐
                     ├──> Cloud Spring Boot API (Java 21, TLS/HTTPS) ──> Private MySQL 8 (port 3306 closed to internet)
Flutter Web (HTTPS) ─┘
```

- **Production Android & Web builds** NEVER use `localhost`, `10.0.2.2`, or private LAN IPs. `ApiConfig.fromEnvironment()` strictly enforces `https://` when `APP_ENV=production`.
- **MySQL port `3306`** stays inside a private network/VPC — accessible only from the Spring Boot backend.

## 1. Host MySQL 8 Privately
Provision a managed MySQL 8 instance (or private Docker/VPS MySQL with firewall blocking public `3306`).
- Database name: `mealmatrix_db`
- Create a dedicated least-privilege app user (`mealmatrix_app`), not `root`.
- Enable **automated daily backups** with point-in-time recovery.
- Flyway automatically creates/upgrades all tables on backend startup (`ddl-auto: validate`).

## 2. Deploy the Spring Boot Backend (`Backend/Dockerfile`)
Deploy `Common-Template/Backend` to any Java 21 HTTPS container host (e.g., Render, Railway, Fly.io, AWS ECS, Azure Container Apps, DigitalOcean App Platform).

Required **environment variables** (set in hosting dashboard — NEVER commit to Git):
```env
SPRING_PROFILES_ACTIVE=prod
DB_URL=jdbc:mysql://<PRIVATE_DB_HOST>:3306/mealmatrix_db?useSSL=true&serverTimezone=UTC
DB_USERNAME=mealmatrix_app
DB_PASSWORD=<STRONG_SECRET>
JWT_SECRET=<RANDOM_32_PLUS_BYTE_SECRET>
CORS_ALLOWED_ORIGINS=https://your-mealmatrix-web.example.com
ALLOW_INITIAL_ADMIN_REGISTRATION=true   # set false immediately after creating first admin!
```

Health checks:
- Liveness:  `GET https://<YOUR_API_HOST>/api/health`
- Database:  `GET https://<YOUR_API_HOST>/api/health/db`

## 3. Build Production Flutter Web & Android APK
Replace `https://api.yourdomain.com` with your live deployed HTTPS URL:

```powershell
cd "C:\Users\nithy\Desktop\mobile application\Common-Template\Source-Code"

# Production Android APK (global Wi-Fi + mobile data)
& "C:\src\flutter\bin\flutter.bat" build apk --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.yourdomain.com

# Production Flutter Web
& "C:\src\flutter\bin\flutter.bat" build web --release `
  --dart-define=APP_ENV=production `
  --dart-define=API_BASE_URL=https://api.yourdomain.com
```

## 4. Safe Zero-Downtime API Updates
- Keep additive changes backward compatible (optional JSON fields, new endpoints).
- Version breaking changes under `/api/v2/...` so previously installed APKs continue functioning.
- Never drop or rename database columns in a single deployment without a two-step Flyway migration.

## 5. External Network Verification Checklist (Before Claiming Global Access)
- [ ] Call `GET https://<YOUR_API_HOST>/api/health` and `/api/health/db` from a phone on **mobile data** (Wi-Fi off).
- [ ] Test **Flutter Web** against the live HTTPS API.
- [ ] Switch phone between **Wi-Fi ↔ mobile data** mid-session and verify reconnection.
- [ ] Verify **two distinct accounts** join the same family via code and share data while a **third account** receives `403 Forbidden`.
