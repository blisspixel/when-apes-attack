@echo off
setlocal
pushd "%~dp0" || exit /b 2
for %%F in (when-apes-attack.exe when-apes-attack.pck) do (
    if not exist "%%F" goto incomplete
    if %%~zF equ 0 goto incomplete
)
"%CD%\when-apes-attack.exe" %*
set "rc=%errorlevel%"
popd
exit /b %rc%

:incomplete
echo Missing or empty when-apes-attack.exe or when-apes-attack.pck. Re-extract the complete ZIP. 1>&2
popd
exit /b 2
