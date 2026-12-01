@echo off
setlocal
cd /d "%~dp0"
set "R_EXEC=%~dp0Herramientas\R-4.5.3\bin\Rscript.exe"
if not exist "%R_EXEC%" set "R_EXEC=C:\Program Files\R\R-4.5.1\bin\Rscript.exe"
if not exist "04_Resultados\ultima_ejecucion.json" (
 echo Primero ejecuta EJECUTAR_ANALISIS.bat.
 pause
 exit /b 1
)
powershell.exe -NoProfile -Command "$clienteDashboard = [Net.Sockets.TcpClient]::new(); try { $clienteDashboard.Connect('127.0.0.1',7463); $activoDashboard = $true } catch { $activoDashboard = $false }; $clienteDashboard.Dispose(); if (-not $activoDashboard) { Start-Process -FilePath $env:R_EXEC -ArgumentList '--vanilla','03_Codigo/abrir_dashboard.R' -WorkingDirectory (Get-Location).Path -WindowStyle Hidden -RedirectStandardOutput '04_Resultados/servidor.log' -RedirectStandardError '04_Resultados/servidor_error.log' }"
timeout /t 5 /nobreak >nul
start "" "http://127.0.0.1:7463"
echo Dashboard local disponible en http://127.0.0.1:7463
endlocal
