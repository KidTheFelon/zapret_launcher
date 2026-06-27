@echo off
setlocal EnableDelayedExpansion
chcp 65001 > nul
title Zapret Custom Updater
rem =====================
rem Configuration
rem =====================
set "GITHUB_VERSION_URL=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/main/.service/version.txt"
set "GITHUB_RELEASE_URL=https://github.com/Flowseal/zapret-discord-youtube/releases/tag/"
set "GITHUB_DOWNLOAD_URL=https://github.com/Flowseal/zapret-discord-youtube/releases/latest/download/zapret-discord-youtube-"
set "GITHUB_VERSION_FILE_URL=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/main/.service/version.txt"

set "BASE_DIR=%~dp0"
if "%BASE_DIR:~-1%"=="\" set "BASE_DIR=%BASE_DIR:~0,-1%"
set "DOWNLOAD_DIR=%BASE_DIR%\downloads"
set "STAGING_DIR=%DOWNLOAD_DIR%\extract"

set "VERSION_FILE=%DOWNLOAD_DIR%\version.txt"
set "LOCAL_VERSION_FILE=%BASE_DIR%\version.txt"

if not exist "%DOWNLOAD_DIR%" mkdir "%DOWNLOAD_DIR%"

echo Проверяю обновления Запрета...

set "FRESH_INSTALL=0"

if not exist "%BASE_DIR%\bin" set "FRESH_INSTALL=1"
if not exist "%BASE_DIR%\config" set "FRESH_INSTALL=1"

rem =====================
rem Local version
rem =====================
if exist "%LOCAL_VERSION_FILE%" (
    for /f "delims=" %%A in ('type "%LOCAL_VERSION_FILE%"') do set "LOCAL_VERSION=%%A"
) else (
    echo 1.0.0 > "%LOCAL_VERSION_FILE%"
    set "LOCAL_VERSION=1.0.0"
)

set "LOCAL_VERSION=%LOCAL_VERSION: =%"
set "LOCAL_VERSION=%LOCAL_VERSION:`r=%"
set "LOCAL_VERSION=%LOCAL_VERSION:`n=%"

rem =====================
rem Remote version
rem =====================
echo [DOWNLOAD] Сверяю локальную версию с GitHub...

if exist "%SystemRoot%\System32\curl.exe" (
    curl -L -o "%VERSION_FILE%" "%GITHUB_VERSION_FILE_URL%" >nul 2>&1
)

if exist "%VERSION_FILE%" (
    for /f "delims=" %%A in ('type "%VERSION_FILE%"') do set "GITHUB_VERSION=%%A"
) else (
    for /f "delims=" %%A in ('powershell -command "(Invoke-WebRequest -Uri \"%GITHUB_VERSION_URL%\").Content.Trim()" 2^>nul') do set "GITHUB_VERSION=%%A"
)

if not defined GITHUB_VERSION (
    call ;PrintRed "[ERROR] Значение версии не было найдено!"
    pause
    exit /b 1
)

set "GITHUB_VERSION=%GITHUB_VERSION: =%"
set "GITHUB_VERSION=%GITHUB_VERSION:`r=%"
set "GITHUB_VERSION=%GITHUB_VERSION:`n=%"

if "%LOCAL_VERSION%"=="%GITHUB_VERSION%" (
	call :PrintGreen "	[INFO] На компе: %LOCAL_VERSION%"
	call :PrintGreen "	[INFO] На GitHub: %GITHUB_VERSION%"
	) else (
	call :PrintYellow "	[INFO] На компе: %LOCAL_VERSION%"
	call :PrintYellow "	[INFO] На GitHub: %GITHUB_VERSION%"
	)

if "%LOCAL_VERSION%"=="%GITHUB_VERSION%" (
    call :PrintGreen "[OK] Все в порядке, можешь запускать Discord.bat!"
    rmdir /s /q "%DOWNLOAD_DIR%" >nul 2>&1

    if /i "%~1"=="auto" exit /b 0

    pause
    exit /b 0
)

call :PrintYellow "[UPDATE] Новая версия найдена: %GITHUB_VERSION%"

echo.
echo.

rem =====================
rem Mode switch
rem =====================

if "%1"=="auto" goto download
if "%1"=="silent" exit /b 0

set /p CH=Загрузить обновление? (Y/N, Enter=N): 
if not defined CH exit /b 0
set "CH=%CH: =%"
if /i "%CH%" neq "Y" exit /b 0

goto download

rem =====================
rem Download
rem =====================
:download
cls

set "ARCHIVE=%DOWNLOAD_DIR%\update.zip"

call :PrintYellow "[DOWNLOAD] Загружаю архив..."

if exist "%SystemRoot%\System32\curl.exe" (
    curl -L --progress-bar --retry 5 --retry 5 --retry-all-errors --connect-timeout 10 --max-time 300 --fail -o "%ARCHIVE%" "%GITHUB_DOWNLOAD_URL%%GITHUB_VERSION%.zip"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri '%GITHUB_DOWNLOAD_URL%%GITHUB_VERSION%.zip' -OutFile '%ARCHIVE%'"
)

if errorlevel 1 (
    call :PrintRed "		[ERROR] Загрузка завершилась неудачей."
    exit /b 1
)

if not exist "%ARCHIVE%" (
    call :PrintRed "		[ERROR] Загрузка завершилась неудачей."
    pause
    exit /b 1
)

call :PrintYellow "[EXTRACT] Распаковываю..."

if exist "%STAGING_DIR%" rmdir /s /q "%STAGING_DIR%"
mkdir "%STAGING_DIR%"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
"Expand-Archive -Path '%ARCHIVE%' -DestinationPath '%STAGING_DIR%' -Force"

if errorlevel 1 (
    call :PrintRed "		[ERROR] Не получилось распаковать."
    pause
    exit /b 1
)

rem =====================
rem Find wrapper folder
rem =====================

set "ROOT="

for /f "delims=" %%F in ('dir "%STAGING_DIR%\bin" /s /b /ad 2^>nul') do (
    for %%D in ("%%F\..") do (
        set "ROOT=%%~fD"
        goto :found
    )
)

:found
if not defined ROOT (
    call :PrintRed "		[ERROR] Не удалось найти корневую папку с файлами"
    exit /b 1
)

echo [INFO] Корневая папка: !ROOT!

rem =====================
rem CMD-only deploy (NO PowerShell)
rem =====================
set "DEST=%BASE_DIR%"

robocopy "!ROOT!" "%DEST%" /E /NFL /NDL /NJH /NJS /NP

if errorlevel 8 (
    call :PrintRed "		[ERROR] Не получилось скопировать..."
    pause
    exit /b 1
)

rem =====================
rem Cleanup
rem =====================
rmdir /s /q "%STAGING_DIR%"
del /f /q "%ARCHIVE%" >nul 2>&1

cls

echo.
echo.
echo.
echo.

call :PrintGreen "[DONE] Запрет обновлен до версии %GITHUB_VERSION%"

echo %GITHUB_VERSION% > "%LOCAL_VERSION_FILE%"

rmdir /s /q "%DOWNLOAD_DIR%" >nul 2>&1

if /i "%~1"=="auto" exit /b 0

pause

:PrintGreen
powershell -NoProfile -Command "Write-Host \"%~1\" -ForegroundColor Green"
exit /b

:PrintRed
powershell -NoProfile -Command "Write-Host \"%~1\" -ForegroundColor Red"
exit /b

:PrintYellow
powershell -NoProfile -Command "Write-Host \"%~1\" -ForegroundColor Yellow"
exit /b

:center
powershell -NoProfile -Command ^"$w=[Console]::WindowWidth; ^$t='%~1'; ^$p=[Math]::Max(0,($w-$t.Length)/2); ^(' '*$p)+$t"
exit /b

exit /b 0

