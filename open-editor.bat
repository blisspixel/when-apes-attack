@echo off
setlocal EnableExtensions
title When Apes Attack - Godot 4.7 Editor

set "GODOT_EXE="

if defined GODOT_BIN (
    if exist "%GODOT_BIN%" set "GODOT_EXE=%GODOT_BIN%"
)

if not defined GODOT_EXE (
    for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do (
        for /f "delims=" %%F in ('dir /b /s "%%~D\Godot_v4.7*.exe" 2^>nul') do (
            call :try_candidate "%%~F"
        )
    )
)

if not defined GODOT_EXE (
    for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do (
        for /f "delims=" %%F in ('dir /b /s "%%~D\Godot_v4.*.exe" 2^>nul') do (
            call :try_candidate "%%~F"
        )
    )
)

if not defined GODOT_EXE (
    for /f "delims=" %%F in ('where godot 2^>nul') do (
        echo %%~F | findstr /i "\\Microsoft\\WinGet\\Links\\" >nul
        if errorlevel 1 call :try_candidate "%%~F"
    )
)

if not defined GODOT_EXE (
    echo [ERROR] Could not locate Godot 4.7.2 ^(avoiding broken WinGet Links shim^). 1>&2
    echo Install Godot 4.7.2 ^(winget install GodotEngine.GodotEngine^) or set GODOT_BIN to your Godot_v4.7.2 executable path. 1>&2
    exit /b 1
)

"%GODOT_EXE%" -e --path "%~dp0game" %*
exit /b %ERRORLEVEL%

:try_candidate
if defined GODOT_EXE exit /b 0
echo %~nx1 | findstr /i "_console.exe" >nul
if not errorlevel 1 exit /b 0
set "GODOT_EXE=%~1"
exit /b 0
