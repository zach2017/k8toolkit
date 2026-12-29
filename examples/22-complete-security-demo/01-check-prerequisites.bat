@echo off
rem Example 22-complete-security-demo - step 1 of 5: check what the example needs.
rem The steps are listed in 01-check-prerequisites.steps; this file only starts them.
rem Help: 01-check-prerequisites.bat /?
rem Runs from any folder, also from paths with spaces. No WSL or Git Bash.
setlocal
if not defined TK_PSEXE (
  set "TK_PSEXE=powershell.exe"
  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"
)
if not defined TK_PS_EXECUTION_POLICY set "TK_PS_EXECUTION_POLICY=Bypass"
"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%~dp0..\_lib\Invoke-Example.ps1" "%~dp001-check-prerequisites.steps" %*
exit /b %ERRORLEVEL%
