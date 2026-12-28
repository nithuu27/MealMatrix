# MealMatrix Backend (Java 21 + Spring Boot 3.4 + MySQL 8)

REST API backend with BCrypt password hashing, server-side revocable JWT sessions, Flyway schema migrations, strict family-level authorization isolation, and cloud-ready environment configuration.

## 1. Prerequisites
- **Java 21** (verified Temurin 21 installed on this machine)
- **MySQL 8.0** (`mealmatrix_db` database)
- **Maven** (or Maven Wrapper `.\mvnw.cmd` included in this folder)

## 2. Environment Variables (Do NOT Commit Secrets)
Copy `.env.example` values into your shell or cloud host secrets panel:
- `SPRING_PROFILES_ACTIVE=dev` (use `prod` in cloud!)
- `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`
- `JWT_SECRET` (must be `>= 32` bytes random in production)
- `CORS_ALLOWED_ORIGINS` (exact HTTPS origins in production)
- `ALLOW_INITIAL_ADMIN_REGISTRATION` (`false` in production after first admin setup)

## 3. Secure Local MySQL80 Setup & Run (Independent of Flutter)
Run the interactive setup script (prompts for your local password securely — never prints or saves secrets to disk):
```powershell
Set-Location "C:\Users\nithy\Desktop\mobile application\Common-Template\Backend"
.\scripts\setup-local-mysql.ps1
```
Verify live endpoints and CRUD + restart persistence:
```powershell
.\scripts\verify-live-mysql.ps1
```
- API Health: `http://localhost:8080/api/health`
- DB Health:  `http://localhost:8080/api/health/db`

## 4. Run Isolated Tests (H2 MySQL Mode)
```powershell
.\mvnw.cmd clean test
```

## 5. Key REST Endpoints
- `GET  /api/health` / `GET /api/health/db` (public)
- `POST /api/auth/register-admin` | `POST /api/auth/register` | `POST /api/auth/login`
- `POST /api/auth/logout` | `GET /api/auth/me` | `POST /api/auth/change-password`
- `GET  /api/auth/forgot-password-info` *(honest status — no fake email/OTP)*
- `POST /api/families` | `GET /api/families/me`
- `POST /api/families/{id}/join-code` | `DELETE /api/families/{id}/join-code` | `POST /api/families/join`
- `GET/POST/DELETE /api/families/{id}/members`
- `GET/POST/DELETE /api/families/{id}/recipes`
- `GET/POST /api/families/{id}/weekly-plans` & `.../meals` (GET/POST/DELETE) & `.../shopping` (GET/POST/DELETE)
- `GET  /api/families/{id}/weekly-plans/{planId}/nutrition`
- `GET  /api/families/{id}/dashboard/summary`
- `GET  /api/families/{id}/favorites` | `POST /api/families/{id}/favorites/{recipeId}?favorite=true|false`
- `GET/POST/DELETE /api/families/{id}/budgets`, `expenses`, `festivals`, `fasting-days`, `leftovers`
- `GET/POST /api/families/{id}/history`
- `GET  /api/notifications` | `POST /api/notifications/{id}/read`
- `GET/PUT /api/settings` *(persisted in `user_settings` via Flyway V2)*

## 6. Cloud Production Deployment Notes (No Paid Accounts Created Yet)
- Build with `Dockerfile` and deploy to any Java 21 HTTPS host (e.g. Render, Railway, Fly.io, AWS ECS, Azure Container Apps).
- Host MySQL 8 privately (never expose port `3306` publicly!).
- Enable automated daily MySQL backups, HTTPS-only TLS termination, and point health checks at `/api/health`.
- After the initial admin registers in production, set `ALLOW_INITIAL_ADMIN_REGISTRATION=false`.
- Always version breaking API changes (`/api/v2/...`) so installed Android APKs continue working.
