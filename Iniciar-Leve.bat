@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"
set "CHECKROOM_GODOT="
if not "%~1"=="" set "CHECKROOM_GODOT=%~1"
if not defined CHECKROOM_GODOT for %%G in (Godot*.exe godot*.exe) do if exist "%%G" if not defined CHECKROOM_GODOT set "CHECKROOM_GODOT=%%~fG"
if not defined CHECKROOM_GODOT for /f "delims=" %%G in ('where godot.exe 2^>nul') do if not defined CHECKROOM_GODOT set "CHECKROOM_GODOT=%%G"
if not defined CHECKROOM_GODOT (
 echo Arrasta o executavel do Godot 4.7 para este ficheiro .bat.
 echo Ou escreve aqui o caminho completo do executavel:
 set /p "CHECKROOM_GODOT=> "
)
set "CHECKROOM_GODOT=%CHECKROOM_GODOT:"=%"
if not exist "%CHECKROOM_GODOT%" (
 echo Nao foi encontrado o executavel do Godot.
 pause
 exit /b 1
)
"%CHECKROOM_GODOT%" --path "%~dp0." --rendering-method gl_compatibility --rendering-driver opengl3 -- --safe-graphics
if errorlevel 1 pause
endlocal
