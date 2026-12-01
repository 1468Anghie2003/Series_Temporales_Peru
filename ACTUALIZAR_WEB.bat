@echo off
setlocal
cd /d "%~dp0"
set "R_EXEC=%~dp0Herramientas\R-4.5.3\bin\Rscript.exe"
if not exist "%R_EXEC%" set "R_EXEC=C:\Program Files\R\R-4.5.1\bin\Rscript.exe"
"%R_EXEC%" --vanilla "03_Codigo\preparar_web.R"
echo Consulta 08_Pruebas y docs para verificar la preparacion.
pause
endlocal
