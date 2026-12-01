@echo off
setlocal
cd /d "%~dp0"
set "R_EXEC=%~dp0Herramientas\R-4.5.3\bin\Rscript.exe"
if not exist "%R_EXEC%" set "R_EXEC=C:\Program Files\R\R-4.5.1\bin\Rscript.exe"
echo Ejecutando fases. Se consultaran fuentes web y se registrara una nueva corrida.
"%R_EXEC%" --vanilla "03_Codigo\ejecutar_proyecto.R"
echo Revisa 04_Resultados\progreso.json y 06_Bitacoras\Bitacora_Maestra.xlsx
pause
endlocal
