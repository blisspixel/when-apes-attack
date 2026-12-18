@echo off
setlocal EnableExtensions DisableDelayedExpansion
title When Apes Attack (2026+ Edition)

set "GODOT_EXE="
if defined GODOT_BIN (
    if not exist "%GODOT_BIN%" goto missing
    set "GODOT_EXE=%GODOT_BIN%"
    goto launch
)

set "CACHED=%~dp0.godot-downloads\4.8\Godot_v4.8-stable_win64.exe"
if exist "%CACHED%" (
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "if ([BitConverter]::ToString([Security.Cryptography.SHA512]::Create().ComputeHash([IO.File]::OpenRead($env:CACHED))).Replace('-','') -ne 'FDBD4B1DAF5B09ED6C6CEF50E16609C1E598CF3B1B9BF20159AC840ADBECEC26F087AF28691FA6485DFC1880C9B5658CB83E87B9C5048378E02E8984A2D9E8F6') { exit 1 }"
    if errorlevel 1 (
        echo [ERROR] Cannot verify cached Godot 4.8 executable. 1>&2
        exit /b 1
    )
    set "GODOT_EXE=%CACHED%"
    goto launch
)

for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine*") do (
    for /r "%%~D" %%F in (Godot_v4.8*-stable_win64.exe) do set "GODOT_EXE=%%~fF"
)
if not defined GODOT_EXE for %%G in (godot.exe) do set "GODOT_EXE=%%~$PATH:G"
if defined GODOT_EXE goto launch

:missing
echo [ERROR] Install Godot 4.8 or set GODOT_BIN to your Godot executable path. 1>&2
exit /b 1

:launch
"%GODOT_EXE%" --path "%~dp0game" %*
exit /b %ERRORLEVEL%
