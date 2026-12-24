@echo off
chcp 65001 >nul
cd /d "%~dp0Files"

powershell -NoProfile -Command "$p = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^py(thon)?w?[\d.-]*\.exe$' -and $_.CommandLine -like '*olx_jobs_bot.py*' }; if (-not $p) { exit 1 }; $p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; exit 0"
if errorlevel 1 (
    echo Бот не был запущен.
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File animation.ps1 stop
    echo Бот остановлен.
)
ping -n 4 127.0.0.1 >nul
