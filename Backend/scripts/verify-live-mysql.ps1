# Verifies live Spring Boot + MySQL80 endpoints, CRUD, family isolation, and cleanup.
# Run while the backend is running with SPRING_PROFILES_ACTIVE=dev against MySQL80.
# Does NOT print secrets and deletes ONLY its own audit test records via MySQL.

param(
    [string]$BaseUrl = "http://localhost:8080"
)

$ErrorActionPreference = "Stop"

Write-Host "1. Checking API health..."
$apiHealth = Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/health"
Write-Host "   /api/health => $($apiHealth.status) ($($apiHealth.service))"

Write-Host "2. Checking live Database health..."
$dbHealth = Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/health/db"
Write-Host "   /api/health/db => $($dbHealth.status) ($($dbHealth.database))"
if ($dbHealth.database -notmatch "MySQL") {
    throw "Expected MySQL database, got '$($dbHealth.database)'."
}

$suffix = [Guid]::NewGuid().ToString("N").Substring(0, 8)
$email1 = "audit-admin-$suffix@mealmatrix.local"
$email2 = "audit-member-$suffix@mealmatrix.local"
$phone1 = "91" + (Get-Random -Minimum 10000000 -Maximum 99999999)
$phone2 = "92" + (Get-Random -Minimum 10000000 -Maximum 99999999)
$tempPwd = "Audit#" + $suffix + "!1"

Write-Host "3. Registering test accounts & testing family join/isolation..."
$reg1Body = @{ fullName = "Audit Admin $suffix"; email = $email1; countryCode = "+91"; mobileNumber = $phone1; password = $tempPwd } | ConvertTo-Json
try {
    $reg1 = Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/auth/register-admin" -ContentType "application/json" -Body $reg1Body
} catch {
    # If an admin already exists on this DB, register as standard member so we never touch existing admin accounts.
    $reg1 = Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/auth/register" -ContentType "application/json" -Body $reg1Body
}
$token1 = $reg1.token
$headers1 = @{ Authorization = "Bearer $token1" }

$famBody = @{ name = "Audit Family $suffix"; expectedMembers = 2; currencyCode = "INR" } | ConvertTo-Json
$famRes = Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/families" -Headers $headers1 -ContentType "application/json" -Body $famBody
$familyId = $famRes.family.id
$joinCode = $famRes.joinCode
Write-Host "   Created family $familyId with join code $joinCode"

$recipeBody = @{ titleEn = "Audit Idli $suffix"; mealSlot = "breakfast"; dietType = "Vegetarian"; servings = 4 } | ConvertTo-Json
$recipe = Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/families/$familyId/recipes" -Headers $headers1 -ContentType "application/json" -Body $recipeBody
Write-Host "   Created recipe $($recipe.id)"

$reg2Body = @{ fullName = "Audit Member $suffix"; email = $email2; countryCode = "+91"; mobileNumber = $phone2; password = $tempPwd } | ConvertTo-Json
$reg2 = Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/auth/register" -ContentType "application/json" -Body $reg2Body
$headers2 = @{ Authorization = "Bearer $($reg2.token)" }

# Verify outsider is blocked (403) before joining.
$blocked = $false
try {
    Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/families/$familyId/recipes" -Headers $headers2 | Out-Null
} catch {
    if ($_.Exception.Response.StatusCode.value__ -eq 403) { $blocked = $true }
}
if (-not $blocked) { throw "SECURITY FAIL: outsider was not blocked with 403." }
Write-Host "   Verified outsider receives 403 Forbidden."

$joinBody = @{ code = $joinCode; displayName = "Audit Member"; relationship = "Member" } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/families/join" -Headers $headers2 -ContentType "application/json" -Body $joinBody | Out-Null
$sharedRecipes = Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/families/$familyId/recipes" -Headers $headers2
if ($sharedRecipes.Count -lt 1) { throw "Member could not read shared family recipe." }
Write-Host "   Verified member joined and read shared recipe."

$summary = Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/families/$familyId/dashboard/summary" -Headers $headers2
Write-Host "   Dashboard summary => members=$($summary.familyMembers), recipes=$($summary.recipeCount)"

Write-Host ""
Write-Host "4. RESTART PERSISTENCE CHECK:"
Write-Host "   Restart Spring Boot now, then press Enter to re-read recipe $($recipe.id) from MySQL..."
Read-Host | Out-Null
$afterRestart = Invoke-RestMethod -Method Get -Uri "$BaseUrl/api/families/$familyId/recipes" -Headers $headers1
if (-not ($afterRestart | Where-Object { $_.id -eq $recipe.id })) {
    throw "PERSISTENCE FAIL: recipe did not survive backend restart."
}
Write-Host "   PASS: Recipe persisted across Spring Boot restart!"

Write-Host "5. Cleaning up ONLY audit test records ($familyId, $email1, $email2)..."
Invoke-RestMethod -Method Delete -Uri "$BaseUrl/api/families/$familyId/recipes/$($recipe.id)" -Headers $headers1 | Out-Null
Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/auth/logout" -Headers $headers1 | Out-Null
Invoke-RestMethod -Method Post -Uri "$BaseUrl/api/auth/logout" -Headers $headers2 | Out-Null

$mysqlExe = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
if ($env:DB_PASSWORD -and (Test-Path $mysqlExe)) {
    $env:MYSQL_PWD = $env:DB_PASSWORD
    $dbUser = if ($env:DB_USERNAME) { $env:DB_USERNAME } else { "root" }
    & $mysqlExe -u $dbUser -h 127.0.0.1 -P 3306 mealmatrix_db -e "DELETE FROM families WHERE id = '$familyId'; DELETE FROM users WHERE email IN ('$email1', '$email2');"
    Remove-Item Env:MYSQL_PWD -ErrorAction SilentlyContinue
    Write-Host "   PASS: Audit rows deleted cleanly from MySQL."
} else {
    Write-Host "   NOTE: Set DB_PASSWORD to auto-delete test users/family rows from MySQL."
}
