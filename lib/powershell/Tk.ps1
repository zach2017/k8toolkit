# =============================================================================
# Tk.ps1 - loader for the Kubernetes Platform Toolkit PowerShell library.
#
# Every task script dot-sources this one file. Paths are resolved from the
# location of this file, so scripts work from any directory and from paths
# that contain spaces. Works on Windows PowerShell 5.1 and PowerShell 7+,
# without WSL or Git Bash.
# =============================================================================
$global:TkLibDir = $PSScriptRoot
$global:TkRoot = [IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot, '..', '..'))
$global:TkCommonDir = [IO.Path]::Combine($global:TkRoot, 'lib', 'common')
foreach ($part in 'Core', 'Config', 'Args', 'Output', 'Kube', 'Check', 'Tools', 'Logs', 'Secrets', 'Domain', 'Platform', 'Backup', 'Images') {
    . ([IO.Path]::Combine($PSScriptRoot, "Tk.$part.ps1"))
}
