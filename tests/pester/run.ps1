# -----------------------------------------------------------------------------
# run.ps1 - PowerShell-side checks of the toolkit. Works with PowerShell 7 and
# with Windows PowerShell 5.1. Nothing is installed.
#
#   run.ps1 powershell-syntax   parse every .ps1 file
#   run.ps1 psscriptanalyzer    PSScriptAnalyzer (when the module is installed)
#   run.ps1 pester              the tests in this folder: with Pester 5 when it
#                               is installed, otherwise with the small built-in
#                               runner below
#   run.ps1 batch               only the tests of the .bat entry points (Windows)
#
# The last line of the output is a one-line summary.
# Exit codes: 0 passed, 1 failed, 3 a needed module is not installed (NOT RUN),
#             16 does not apply to this operating system (N/A).
# -----------------------------------------------------------------------------
param([Parameter(Position = 0)][string]$Action = 'pester')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath ([IO.Path]::Combine($PSScriptRoot, '..', '..'))).Path
$onWindows = ($env:OS -eq 'Windows_NT')

function Get-ToolkitPs1 {
    foreach ($d in @('scripts', 'lib', 'examples', 'tests')) {
        $p = [IO.Path]::Combine($root, $d)
        if (Test-Path -LiteralPath $p) { Get-ChildItem -LiteralPath $p -Recurse -Filter '*.ps1' -File }
    }
}

# --- A small test runner with the Pester words the tests use -------------------
# Used only when Pester 5 is not installed, so that the tests can run anywhere.
# Supported: Describe, Context, It (-Skip), BeforeAll, AfterAll and
# Should -Be / -Match / -BeTrue / -BeFalse / -BeNullOrEmpty, each with -Not.
$script:Mini = @{ Passed = 0; Failed = 0; Skipped = 0; Path = New-Object System.Collections.ArrayList; After = New-Object System.Collections.ArrayList }
function Invoke-MiniBlock([string]$Name, [scriptblock]$Fixture) {
    [void]$script:Mini.Path.Add($Name)
    $mark = $script:Mini.After.Count
    try { & $Fixture }
    catch { $script:Mini.Failed++; Write-Output ("FAIL  " + ($script:Mini.Path -join ' / ') + ": " + $_.Exception.Message) }
    finally {
        while ($script:Mini.After.Count -gt $mark) {
            $b = $script:Mini.After[$script:Mini.After.Count - 1]; $script:Mini.After.RemoveAt($script:Mini.After.Count - 1)
            try { & $b } catch { Write-Output ("AfterAll failed: " + $_.Exception.Message) }
        }
        $script:Mini.Path.RemoveAt($script:Mini.Path.Count - 1)
    }
}
function Use-MiniRunner {
    function global:Describe { param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Fixture) Invoke-MiniBlock $Name $Fixture }
    function global:Context { param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Fixture) Invoke-MiniBlock $Name $Fixture }
    function global:BeforeAll { param([Parameter(Position = 0)][scriptblock]$Block) & $Block }
    function global:AfterAll { param([Parameter(Position = 0)][scriptblock]$Block) [void]$script:Mini.After.Add($Block) }
    function global:It {
        param([Parameter(Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Test, [switch]$Skip)
        $full = (@($script:Mini.Path) + $Name) -join ' / '
        if ($Skip) { $script:Mini.Skipped++; Write-Output "SKIP  $full"; return }
        try { & $Test; $script:Mini.Passed++; Write-Output "ok    $full" }
        catch { $script:Mini.Failed++; Write-Output "FAIL  $full"; Write-Output ("      " + $_.Exception.Message) }
    }
    function global:Should {
        param([Parameter(ValueFromPipeline = $true)]$ActualValue, [switch]$Not, [switch]$Be, [switch]$Match, [switch]$BeTrue, [switch]$BeFalse, [switch]$BeNullOrEmpty, [Parameter(Position = 0)]$ExpectedValue)
        begin { $items = New-Object System.Collections.ArrayList }
        process { [void]$items.Add($ActualValue) }
        end {
            $actual = if ($items.Count -eq 0) { $null } elseif ($items.Count -eq 1) { $items[0] } else { $items.ToArray() }
            $shown = if ($null -eq $actual) { '(nothing)' } else { $t = [string]$actual; if ($t.Length -gt 300) { $t.Substring(0, 300) + ' ...' } else { $t } }
            if ($Be) { $ok = ($actual -eq $ExpectedValue); $what = "be '$ExpectedValue'" }
            elseif ($Match) { $ok = ([string]$actual -match $ExpectedValue); $what = "match '$ExpectedValue'" }
            elseif ($BeTrue) { $ok = [bool]$actual; $what = 'be true' }
            elseif ($BeFalse) { $ok = -not [bool]$actual; $what = 'be false' }
            elseif ($BeNullOrEmpty) { $ok = ($null -eq $actual -or ([string]$actual) -eq '' -or ($actual -is [array] -and $actual.Count -eq 0)); $what = 'be empty' }
            else { throw 'This test uses a Should form that the built-in runner does not know. Install Pester 5.' }
            if ($Not) { $ok = -not $ok; $what = "not $what" }
            if (-not $ok) { throw "Expected the value to $what, but it was: $shown" }
        }
    }
}

function Invoke-ToolkitTests([string[]]$Files) {
    $pester = Get-Module -ListAvailable -Name Pester | Where-Object { $_.Version.Major -ge 5 } | Sort-Object Version -Descending | Select-Object -First 1
    if ($pester) {
        Import-Module $pester.Path -Force
        $cfg = New-PesterConfiguration
        $cfg.Run.Path = $Files
        $cfg.Run.PassThru = $true
        $cfg.Output.Verbosity = 'Normal'
        $r = Invoke-Pester -Configuration $cfg
        Write-Output "$($r.PassedCount) tests passed, $($r.FailedCount) failed, $($r.SkippedCount) skipped (Pester $($pester.Version))"
        if ($r.FailedCount -gt 0 -or $r.Result -ne 'Passed') { exit 1 }
        exit 0
    }
    Use-MiniRunner
    foreach ($f in $Files) { Invoke-MiniBlock ([IO.Path]::GetFileName($f)) ([scriptblock]::Create(". '" + $f.Replace("'", "''") + "'")) }
    Write-Output "$($script:Mini.Passed) tests passed, $($script:Mini.Failed) failed, $($script:Mini.Skipped) skipped (built-in runner; Pester 5 is not installed)"
    if ($script:Mini.Failed -gt 0) { exit 1 }
    exit 0
}

switch ($Action) {
    'powershell-syntax' {
        $n = 0; $bad = 0
        foreach ($f in (Get-ToolkitPs1)) {
            $n++; $errors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$errors)
            if ($errors -and $errors.Count -gt 0) { $bad++; Write-Output "$($f.FullName): $($errors[0].Message)" }
        }
        if ($bad -gt 0) { Write-Output "$bad of $n files have syntax errors"; exit 1 }
        Write-Output "$n files"
        exit 0
    }
    'psscriptanalyzer' {
        if (-not (Get-Module -ListAvailable -Name PSScriptAnalyzer)) { Write-Output 'the PowerShell module PSScriptAnalyzer is not installed'; exit 3 }
        Import-Module PSScriptAnalyzer
        $settings = [IO.Path]::Combine($PSScriptRoot, 'PSScriptAnalyzerSettings.psd1')
        $found = @()
        $found += @(Invoke-ScriptAnalyzer -Path ([IO.Path]::Combine($root, 'lib', 'powershell')) -Recurse -Settings $settings)
        $found += @(Invoke-ScriptAnalyzer -Path ([IO.Path]::Combine($root, 'tests')) -Recurse -Settings $settings)
        # The generated scripts all have the same shape: errors only.
        $found += @(Invoke-ScriptAnalyzer -Path ([IO.Path]::Combine($root, 'scripts')) -Recurse -Severity Error)
        $errors = @($found | Where-Object { $_.Severity -eq 'Error' -or $_.Severity -eq 'ParseError' })
        $warnings = @($found | Where-Object { $_.Severity -eq 'Warning' })
        foreach ($d in ($errors + $warnings)) { Write-Output ("{0}  {1}:{2}  {3}  {4}" -f $d.Severity, $d.ScriptName, $d.Line, $d.RuleName, $d.Message) }
        if ($errors.Count -gt 0) { Write-Output "$($errors.Count) errors, $($warnings.Count) warnings"; exit 1 }
        Write-Output "no errors, $($warnings.Count) warnings (listed in the log)"
        exit 0
    }
    'pester' { Invoke-ToolkitTests @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.Tests.ps1' -File | Sort-Object Name | ForEach-Object { $_.FullName }) }
    'batch' {
        if (-not $onWindows) { Write-Output 'the .bat entry points can only run on Windows'; exit 16 }
        Invoke-ToolkitTests @([IO.Path]::Combine($PSScriptRoot, 'Batch.Tests.ps1'))
    }
    default { Write-Output "Unknown action: $Action (use powershell-syntax, psscriptanalyzer, pester or batch)"; exit 2 }
}
