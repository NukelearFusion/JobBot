@echo off
chcp 65001 >nul
cd /d "%~dp0Files"

powershell -NoProfile -Command "if (Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^py(thon)?w?[\d.-]*\.exe$' -and $_.CommandLine -like '*olx_jobs_bot.py*' }) { exit 1 }"
if errorlevel 1 (
    echo Бот уже запущен.
    ping -n 4 127.0.0.1 >nul
    exit /b
)

call :find_python
if not defined PY call :install_python
if not defined PY (
    pause
    exit /b
)

if not exist ".env" (
    copy ".env.example" ".env" >nul
    echo Впишите токен бота в открывшийся файл и сохраните его. Потом вернитесь в это окно.
    start "" notepad ".env"
    pause
)

%PY% olx_jobs_bot.py --check
if errorlevel 1 (
    pause
    exit /b
)

start "OLX Job Bot" /min %PY% olx_jobs_bot.py
call :animation start
echo Бот запущен. Окно с логом свёрнуто на панели задач.
ping -n 4 127.0.0.1 >nul
exit /b


:find_python
set "PY="
for %%p in (py python) do if not defined PY (
    %%p -c "import sys; sys.exit(sys.version_info < (3, 9))" >nul 2>&1 && set "PY=%%p"
)
exit /b


:install_python
echo Для бота нужен Python 3.9 или новее, на этом компьютере его нет.
choice /c YN /n /m "Установить? Y - да, N - нет (английская раскладка): "
if errorlevel 2 (
    echo Без Python бот не запустится.
    exit /b
)
winget install --id Python.Python.3.13 -e --source winget --scope user --silent --custom "InstallLauncherAllUsers=0" --accept-package-agreements --accept-source-agreements
rem Это окно открыто со старым PATH, берём новый из реестра
for /f "delims=" %%p in ('powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')"') do set "PATH=%%p"
call :find_python
if not defined PY (
    echo Python не установился. Скачайте его с открывшейся страницы, установите и запустите start.bat ещё раз.
    start "" "https://www.python.org/downloads/"
    exit /b
)
call :animation python
echo Python установлен.
exit /b


:animation
powershell -NoProfile -ExecutionPolicy Bypass -File animation.ps1 %1
exit /b
