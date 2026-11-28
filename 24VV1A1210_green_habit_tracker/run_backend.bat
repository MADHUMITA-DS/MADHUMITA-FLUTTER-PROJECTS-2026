@echo off
title Green Habit Tracker Backend Server
echo ===================================================
echo   Starting Green Habit Tracker Spring Boot Backend
echo ===================================================
echo.

cd /d "%~dp0backend"

REM Optional DB configuration defaults
if "%DB_HOST%"=="" set DB_HOST=localhost
if "%DB_PORT%"=="" set DB_PORT=3306
if "%DB_NAME%"=="" set DB_NAME=green_habit_tracker
if "%DB_USERNAME%"=="" set DB_USERNAME=root

echo Database Configuration:
echo Host:     %DB_HOST%
echo Port:     %DB_PORT%
echo Database: %DB_NAME%
echo Username: %DB_USERNAME%
echo.
echo If your MySQL has a password, set it before running:
echo   set DB_PASSWORD=your_password
echo.
echo Starting Spring Boot on http://localhost:8080 ...
call mvnw.cmd spring-boot:run
pause
