@echo off
setlocal
cd /d "%~dp0"
"%~dp0Herramientas\R-4.5.3\bin\Rscript.exe" --vanilla "03_Codigo\ejecutar_proyecto.R" --actualizar
pause
endlocal
