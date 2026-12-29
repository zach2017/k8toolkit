@echo off
rem Example 22-complete-security-demo - step 3 of 5: verify.
rem The steps are listed in 03-verify.steps; this file only starts them.
rem Help: 03-verify.bat /?
rem Runs from any folder, also from paths with spaces. No WSL or Git Bash.
setlocal
if not defined TK_PSEXE (
  set "TK_PSEXE=powershell.exe"
  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"
)
if not defined TK_PS_EXECUTION_POLICY set "TK_PS_EXECUTION_POLICY=Bypass"
"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%~dp0..\_lib\Invoke-Example.ps1" "%~dp003-verify.steps" %*
exit /b %ERRORLEVEL%
