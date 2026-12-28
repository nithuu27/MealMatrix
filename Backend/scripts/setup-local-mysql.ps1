# Secure interactive local MySQL80 setup for MealMatrix Backend (dev profile).
# - Requests credentials interactively in your local PowerShell session.
# - Never prints passwords and never writes secrets to source files or Git.

$ErrorActionPreference = "Stop"

$mysqlExe = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
if (-not (Test-Path $mysqlExe)) {
    throw "mysql.exe not found at $mysqlExe. Install MySQL Server 8.0 or adjust path."
}

$svc = Get-Service -Name "MySQL80" -ErrorAction SilentlyContinue
if (-not $svc) {
    throw "Windows service MySQL80 is not installed."
}
if ($svc.Status -ne "Running") {
    Write-Host "Starting MySQL80 service..."
    Start-Service -Name "MySQL80"
}
Write-Host "MySQL80 service status: $((Get-Service MySQL80).Status)"
& $mysqlExe --version

$dbHost = Read-Host "MySQL host [127.0.0.1]"
if ([string]::IsNullOrWhiteSpace($dbHost)) { $dbHost = "127.0.0.1" }
$dbPort = Read-Host "MySQL port [3306]"
if ([string]::IsNullOrWhiteSpace($dbPort)) { $dbPort = "3306" }
$dbUser = Read-Host "MySQL username [root]"
if ([string]::IsNullOrWhiteSpace($dbUser)) { $dbUser = "root" }

$securePwd = Read-Host -AsSecureString "MySQL password for '$dbUser' (hidden)"
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
try {
    $plainPwd = [Runtime.InteropServices.Marshal]::PtrToStringUni($bstr)
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}

if ([string]::IsNullOrEmpty($plainPwd)) {
    throw "No password entered. Aborting without attempting a blank-password login."
}

$tmpCnf = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "mm_mysql_" + [Guid]::NewGuid().ToString("N") + ".cnf")
try {
    # Escape backslashes and double-quotes for MySQL option file syntax.
    $escapedPwd = $plainPwd.Replace("\", "\\").Replace('"', '\"')
    $cnfLines = @(
        "[client]"
        "host=$dbHost"
        "port=$dbPort"
        "user=$dbUser"
        "password=`"$escapedPwd`""
    )
    [System.IO.File]::WriteAllLines($tmpCnf, $cnfLines, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host "Testing connection and permissions (password hidden)..."
    & $mysqlExe "--defaults-extra-file=$tmpCnf" -e "SELECT VERSION() AS mysql_version; SHOW GRANTS FOR CURRENT_USER();"
    if ($LASTEXITCODE -ne 0) {
        throw "MySQL authentication failed. Verify username/password locally."
    }

    Write-Host "Ensuring database 'mealmatrix_db' exists (utf8mb4)..."
    & $mysqlExe "--defaults-extra-file=$tmpCnf" -e "CREATE DATABASE IF NOT EXISTS mealmatrix_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; SHOW DATABASES LIKE 'mealmatrix_db';"
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create or verify mealmatrix_db. Check user privileges."
    }
} finally {
    $escapedPwd = $null
    if (Test-Path $tmpCnf) { Remove-Item $tmpCnf -Force -ErrorAction SilentlyContinue }
}

# Export strictly to the current shell session (never persisted to disk).
$env:SPRING_PROFILES_ACTIVE = "dev"
$env:DB_URL = "jdbc:mysql://${dbHost}:${dbPort}/mealmatrix_db?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC"
$env:DB_USERNAME = $dbUser
$env:DB_PASSWORD = $plainPwd
if ([string]::IsNullOrWhiteSpace($env:JWT_SECRET)) {
    $bytes = New-Object byte[] 48
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $env:JWT_SECRET = [Convert]::ToBase64String($bytes)
    Write-Host "Generated session-only random JWT_SECRET (not saved to disk)."
}

$plainPwd = $null
Write-Host ""
Write-Host "Environment configured for THIS PowerShell session only."
Write-Host "Next step: run the backend (Flyway V1/V2 + Hibernate validate will run on startup):"
Write-Host "  Set-Location 'C:\Users\nithy\Desktop\mobile application\Common-Template\Backend'"
Write-Host "  .\mvnw.cmd spring-boot:run '-Dspring-boot.run.profiles=dev'"
Write-Host ""
$startNow = Read-Host "Start Spring Boot backend now? (y/N)"
if ($startNow -eq "y" -or $startNow -eq "Y") {
    $backendDir = Split-Path -Parent $PSScriptRoot
    Set-Location $backendDir
    & ".\mvnw.cmd" spring-boot:run "-Dspring-boot.run.profiles=dev"
}
