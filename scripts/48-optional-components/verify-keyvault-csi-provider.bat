@echo off
rem ===========================================================================
rem verify-keyvault-csi-provider.bat - Windows entry point for verify-keyvault-csi-provider.ps1
rem Verify that the Azure Key Vault provider for the Secrets Store CSI driver is installed correctly - release deployed, pods ready, nothing crashing, not exposed by accident.
rem
rem Runs from any folder, also from paths with spaces. No WSL or Git Bash.
rem All arguments and the exit code are passed through unchanged.
rem Set TK_PSEXE to choose the PowerShell executable, and
rem TK_PS_EXECUTION_POLICY to change the process-scope policy (see SECURITY.md).
rem ===========================================================================
setlocal
set "TK_PS1=%~dpn0.ps1"
if not defined TK_PSEXE (
  set "TK_PSEXE=powershell.exe"
  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"
)
if not defined TK_PS_EXECUTION_POLICY set "TK_PS_EXECUTION_POLICY=Bypass"
if not exist "%TK_PS1%" (
  echo ERROR: missing "%TK_PS1%" 1>&2
  exit /b 3
)
if "%~1"=="/?" goto :tk_help
"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%TK_PS1%" %*
exit /b %ERRORLEVEL%
:tk_help
"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%TK_PS1%" --help
exit /b %ERRORLEVEL%
