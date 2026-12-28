@echo off
rem Starts the game. Looks for Godot 4.7 next to this file, in a folder next to it, and in Downloads.
setlocal
cd /d "%~dp0"
set "GD="
for %%F in ("%~dp0Godot_v4.7*win64.exe" "%USERPROFILE%\Downloads\Godot_v4.7*win64.exe") do if not exist "%%~F\" set "GD=%%~F"
for /d %%D in ("%~dp0Godot_v4.7*" "%USERPROFILE%\Downloads\Godot_v4.7*") do for %%F in ("%%~D\Godot_v4.7*win64.exe") do set "GD=%%~F"

if not defined GD (
	echo.
	echo   Marrow needs Godot 4.7.2, and it is not here yet.
	echo.
	echo   1. Get it for free: https://godotengine.org/download/archive/4.7.2-stable/
	echo      Choose Windows, Standard, x86_64.
	echo   2. Unzip it into this folder, or into Downloads.
	echo   3. Start this file again.
	echo.
	pause
	exit /b 1
)

if not exist ".godot\global_script_class_cache.cfg" (
	echo.
	echo   First start. Getting the game ready, this takes a moment...
	"%GD%" --headless --path . --import >nul 2>&1
)
start "" "%GD%" --path .
