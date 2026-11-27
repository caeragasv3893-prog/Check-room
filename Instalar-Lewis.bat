@echo off
setlocal
cd /d "%~dp0"
if not exist "player.tscn" (
  echo Extrai o ZIP na raiz do CheckRoom, junto ao player.tscn.
  pause
  exit /b 1
)
set "BLENDER="
for /f "delims=" %%I in ('where blender.exe 2^>nul') do if not defined BLENDER set "BLENDER=%%I"
if not defined BLENDER for /d %%D in ("%ProgramFiles%\Blender Foundation\Blender*") do if exist "%%~fD\blender.exe" set "BLENDER=%%~fD\blender.exe"
if not defined BLENDER (
  echo Indica o caminho do blender.exe. Podes arrastar o ficheiro para esta janela.
  set /p "BLENDER=Blender: "
)
set "BLENDER=%BLENDER:"=%"
if not exist "%BLENDER%" (
  echo Blender nao encontrado. Instala o Blender 4.x e tenta novamente.
  pause
  exit /b 1
)
"%BLENDER%" --background --disable-autoexec "Tools\Lewis.blend" --python-exit-code 1 --python "Tools\exportar_lewis.py"
if errorlevel 1 (
  echo Falha na exportacao. Copia o erro apresentado acima.
  pause
  exit /b 1
)
echo Concluido. Abre o CheckRoom no Godot e aguarda a importacao do GLB.
pause
