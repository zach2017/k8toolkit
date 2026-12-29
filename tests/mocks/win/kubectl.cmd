@echo off
rem Stand-in for kubectl in the tests; see mock-tool.ps1.
setlocal
set "TK_MOCK_TOOL=kubectl"
if not defined TK_PSEXE (
  set "TK_PSEXE=powershell.exe"
  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"
)
"%TK_PSEXE%" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0mock-tool.ps1" %*
exit /b %ERRORLEVEL%
