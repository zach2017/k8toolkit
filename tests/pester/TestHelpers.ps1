# -----------------------------------------------------------------------------
# TestHelpers.ps1 - shared by the PowerShell tests. Dot-source it in BeforeAll.
#
# Invoke-TkTest NAME ARGUMENTS [-Mode refused] [-NoMocks] [-Batch]
#   runs a toolkit script in its own PowerShell process with the stand-ins for
#   kubectl, helm, docker and az first in PATH, and returns
#   @{ Code = exit code; Text = output; Calls = what the tools were asked }.
# The functions are global on purpose: they must be visible in every test
# block, with Pester and with the built-in runner of run.ps1.
# -----------------------------------------------------------------------------
$global:TkTest = @{}
$global:TkTest.Root = (Resolve-Path -LiteralPath ([IO.Path]::Combine($PSScriptRoot, '..', '..'))).Path
$global:TkTest.OnWindows = ($env:OS -eq 'Windows_NT')
$global:TkTest.Mocks = [IO.Path]::Combine($global:TkTest.Root, 'tests', 'mocks', $(if ($global:TkTest.OnWindows) { 'win' } else { 'bin' }))
$global:TkTest.Work = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'tk-test-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($global:TkTest.Work)
$global:TkTest.Log = [IO.Path]::Combine($global:TkTest.Work, 'calls.log')
$global:TkTest.Exe = (Get-Process -Id $PID).Path

function global:Get-TkTestScript([string]$Name, [string]$Extension = 'ps1') {
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkTest.Root, 'lib', 'common', 'script-map.tsv'))) {
        $c = $line.Split("`t")
        if ($c[0] -ceq $Name) { return [IO.Path]::Combine($global:TkTest.Root, $c[1].Replace('/', [IO.Path]::DirectorySeparatorChar), "$Name.$Extension") }
    }
    throw "Unknown script in a test: $Name"
}

function global:Invoke-TkTest {
    param([string]$Name, [string[]]$Arguments = @(), [string]$Mode = '', [switch]$NoMocks, [switch]$Batch, [string]$ScriptPath = '')
    [IO.File]::WriteAllText($global:TkTest.Log, '')
    $saved = @{}
    foreach ($k in @('PATH', 'KUBECONFIG', 'TK_MOCK_LOG', 'TK_MOCK_MODE', 'TK_NON_INTERACTIVE', 'NO_COLOR', 'TK_PROFILE', 'KUBE_CONTEXT', 'TK_DRY_RUN', 'TK_ASSUME_YES', 'TK_PSEXE')) { $saved[$k] = [Environment]::GetEnvironmentVariable($k) }
    try {
        $sep = [IO.Path]::PathSeparator
        $system = if ($global:TkTest.OnWindows) { [IO.Path]::Combine($env:SystemRoot, 'System32') + $sep + $env:SystemRoot + $sep + [IO.Path]::Combine($env:SystemRoot, 'System32', 'WindowsPowerShell', 'v1.0') + $sep + [IO.Path]::GetDirectoryName($global:TkTest.Exe) } else { '/usr/bin:/bin' }
        $env:PATH = if ($NoMocks) { $system } else { $global:TkTest.Mocks + $sep + $system }
        $env:KUBECONFIG = [IO.Path]::Combine($global:TkTest.Work, 'no-kubeconfig')
        $env:TK_MOCK_LOG = $global:TkTest.Log
        $env:TK_MOCK_MODE = $Mode
        $env:TK_NON_INTERACTIVE = '1'; $env:NO_COLOR = '1'
        $env:TK_PSEXE = $global:TkTest.Exe
        foreach ($k in @('TK_PROFILE', 'KUBE_CONTEXT', 'TK_DRY_RUN', 'TK_ASSUME_YES')) { [Environment]::SetEnvironmentVariable($k, $null) }
        if ($Batch) {
            $path = if ($ScriptPath) { $ScriptPath } else { Get-TkTestScript $Name 'bat' }
            $out = @($null | & $path @Arguments 2>&1 | ForEach-Object { [string]$_ })
        } else {
            $path = if ($ScriptPath) { $ScriptPath } else { Get-TkTestScript $Name 'ps1' }
            $out = @($null | & $global:TkTest.Exe -NoLogo -NoProfile -NonInteractive -File $path @Arguments 2>&1 | ForEach-Object { [string]$_ })
        }
        $code = $LASTEXITCODE
    } finally {
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
    $calls = @([IO.File]::ReadAllLines($global:TkTest.Log) | Where-Object { $_ -and $_ -notmatch "config`t(current-context|view)" })
    return @{ Code = $code; Text = ($out -join "`n"); Calls = ($calls -join "`n") }
}

function global:Remove-TkTestWork {
    if ($global:TkTest.Work -and (Test-Path -LiteralPath $global:TkTest.Work)) { Remove-Item -LiteralPath $global:TkTest.Work -Recurse -Force -ErrorAction SilentlyContinue }
}
