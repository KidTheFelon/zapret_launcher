@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion
cd /d "%~dp0"
rem Auto-check and update before running Discord
call update_checker.bat auto

REM Папка, где лежат остальные батники (по умолчанию – та же, где находится этот файл)
set "scripts_folder=%~dp0"

REM Сбор всех .bat файлов, кроме самого себя
set count=0
for %%f in ("%scripts_folder%*.bat") do (
    if /i not "%%~nxf"=="%~nx0" (
        if /i not "%%~nxf"=="update_checker.bat" (
             if /i not "%%~nxf"=="service.bat" (
                  set /a count+=1
                  set "script[!count!]=%%f"          !полный путь к файлу
                  set "script_name[!count!]=%%~nxf"  !имя файла для отображения
	set "script_type[!count!]=обычный"
                  )
             )
        )
)

if exist "%scripts_folder%service.bat" (
   set /a count+=1
   set "script[!count!]=%scripts_folder%service.bat"
    set "script_name[!count!]=Сервис"
    set "script_type[!count!]=сервис"
)

REM Если других батников нет – завершаем работу
if %count%==0 (
    echo В папке нет других .bat файлов.
    pause
    exit /b
)

:menu
cls
echo Доступные скрипты:
echo.
for /l %%i in (1,1,%count%) do (
    if "!script_type[%%i]!"=="обычный" (
         echo %%i. !script_name[%%i]!
    )
)

set has_service=0
for /l %%i in (1,1,%count%) do (
    if "!script_type[%%i]!"=="сервис" set has_service=1
)
if !has_service! equ 1 (
    echo.
    echo.
    echo ==== Сервис ====
    for /l %%i in (1,1,%count%) do (
         if "!script_type[%%i]!"=="сервис" (
             echo %%i. Сервис
         )
    )
)
echo.
echo 0. Выход
echo.

set /p choice="Выберите номер (0-%count%): "

if "%choice%"=="0" exit /b

REM Проверка, что введено корректное число
set /a num=choice 2>nul
if %num% equ %choice% if %num% geq 1 if %num% leq %count% (
        if "!script_type[%num%]!"=="обычный" (
            cls
            echo Запуск !script_name[%num%]!...
            REM Запуск в текущем окне (флаг /b) и немедленное завершение главного батника
            start "!script_name[%num%]!" cmd /c "!script[%num%]!"
            timeout /t 8 /nobreak > nul
            call :start_discord
            exit
         ) else (
                 cls
        	echo Запуск !script_name[%num%]!...
        	start "" /wait "!script[%num%]!"
                 goto menu
         )
) else (
    echo Неверный выбор.
    pause
    goto menu
)

:start_discord
echo.
echo ========================================
echo Запуск Discord через Update.exe...
echo ========================================
echo.

if exist "%LOCALAPPDATA%\Discord\Update.exe" (
    echo [OK] Найден Update.exe, запускаем Discord
    start "" "%LOCALAPPDATA%\Discord\Update.exe" --processStart Discord.exe
    echo [OK] Команда запуска выполнена
    exit /b 0
) else (
    echo [ERROR] Не удалось найти Update.exe!
    echo.
    echo Пожалуйста, убедитесь что Discord установлен или запустите его вручную.
    echo.
    pause
    exit /b 1
)
