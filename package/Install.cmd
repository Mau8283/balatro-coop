@echo off
setlocal
cd /d "%~dp0"
set "src=%ProgramFiles(x86)%\Steam\steamapps\common\Balatro"
if not "%~1"=="" set "src=%~1"
if exist "%src%\Balatro.exe" goto copygame
echo Drag your Steam Balatro FOLDER here and press Enter.
set /p "src=> "
set "src=%src:"=%"
:copygame
if not exist "%src%\Balatro.exe" goto fail
if not exist "%src%\steam_api64.dll" goto fail
if exist "%src%\steam_emu.ini" goto fail
for %%F in (https.dll love.dll lua51.dll luasteam.dll mpg123.dll msvcp120.dll msvcr120.dll OpenAL32.dll SDL2.dll steam_api64.dll steam_appid.txt license.txt) do (
  copy /y "%src%\%%F" ".\%%F" >nul || goto fail
)
copy /y "%src%\Balatro.exe" ".\BalatroCoop.exe" >nul || goto fail
echo Installed. Open Play COOP.cmd with Steam running.
exit /b 0
:fail
echo Could not copy the game. Extract the whole ZIP into a new folder and use your Steam Balatro folder.
pause
exit /b 1
