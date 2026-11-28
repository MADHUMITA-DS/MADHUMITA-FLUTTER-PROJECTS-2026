# Green Habit Tracker Backend Server Launcher (PowerShell)
$Host.UI.RawUI.WindowTitle = "Green Habit Tracker Backend Server"

Write-Host "===================================================" -ForegroundColor Green
Write-Host "  Starting Green Habit Tracker Spring Boot Backend" -ForegroundColor Green
Write-Host "===================================================" -ForegroundColor Green

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location -Path "$scriptDir\backend"

if (-not $env:DB_HOST) { $env:DB_HOST = "localhost" }
if (-not $env:DB_PORT) { $env:DB_PORT = "3306" }
if (-not $env:DB_NAME) { $env:DB_NAME = "green_habit_tracker" }
if (-not $env:DB_USERNAME) { $env:DB_USERNAME = "root" }

Write-Host "`nDatabase Configuration:" -ForegroundColor Cyan
Write-Host "Host:     $env:DB_HOST"
Write-Host "Port:     $env:DB_PORT"
Write-Host "Database: $env:DB_NAME"
Write-Host "Username: $env:DB_USERNAME"
Write-Host "`nIf your MySQL password is not empty, run: `$env:DB_PASSWORD = 'your_pass' before starting.`n" -ForegroundColor Yellow

Write-Host "Starting Spring Boot on http://localhost:8080 ...`n" -ForegroundColor Green
& .\mvnw.cmd spring-boot:run
