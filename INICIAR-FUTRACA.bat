@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>nul
if %errorlevel%==0 (
  start "" cmd /c "timeout /t 2 >nul & start http://127.0.0.1:8765/html/index.html"
  py -m http.server 8765
) else (
  where python >nul 2>nul
  if %errorlevel%==0 (
    start "" cmd /c "timeout /t 2 >nul & start http://127.0.0.1:8765/html/index.html"
    python -m http.server 8765
  ) else (
    echo Python 3 nao encontrado. Instale Python ou inicie um servidor HTTP nesta pasta.
    pause
  )
)
