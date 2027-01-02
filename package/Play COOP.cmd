@echo off
setlocal
cd /d "%~dp0"
if not exist "Balatro.exe" goto missing
if not exist "love.dll" goto missing
if not exist "version.dll" goto missing
if not exist "Mods\BalatroCoop\duo.lua" goto missing
if not exist "Mods\PerfilCoop\perfil.lua" goto missing
if /i "%~1"=="--check" exit /b 0
rem Steam sets other numbers when this is opened from the library: this is the one of Balatro
set "SteamAppId=2379780"
set "SteamGameId=2379780"
start "" "%~dp0Balatro.exe" --disable-console --mod-dir "%~dp0Mods"
exit /b 0
:missing
echo.
echo Drag ALL files from the ZIP into the folder containing Balatro.exe (next to love.dll).
echo Then open "Play COOP.cmd".
echo.
echo Arrastra TODO el contenido del ZIP a la carpeta donde esta Balatro.exe (junto a love.dll).
echo Despues abre "Play COOP.cmd".
echo.
pause
exit /b 1
