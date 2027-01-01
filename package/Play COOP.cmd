@echo off
cd /d "%~dp0"
rem A test build used another folder name: two copies of the mod must not load together
if exist "Mods\BalatroDuo\duo.lua" move "Mods\BalatroDuo" "old-mod-folder" >nul
if exist "Mods\BalatroDuo\duo.lua" goto old
if not exist "BalatroCoop.exe" (
  call "%~dp0Install.cmd"
  if errorlevel 1 exit /b 1
)
if not exist "version.dll" goto error
if not exist "Mods\PerfilCoop\perfil.lua" goto error
if not exist "Mods\BalatroCoop\duo.lua" goto error
start "" "BalatroCoop.exe" --disable-console --mod-dir "%~dp0Mods"
exit /b
:old
echo Close the game and delete the folder Mods\BalatroDuo, then try again.
pause
exit /b 1
:error
echo Some files are missing. Extract the whole Balatro Coop ZIP again.
pause
