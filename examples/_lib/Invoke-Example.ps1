# -----------------------------------------------------------------------------
# Invoke-Example.ps1 - the Windows form of run-example.sh: runs the steps of
# one example, one toolkit script after the other. The NN-name.bat files in
# the example folders start it with their own NN-name.steps file.
#
# Usage: Invoke-Example.ps1 STEPS-FILE [OPTIONS]      (see --help of any step)
# Works with Windows PowerShell 5.1 and PowerShell 7.
# -----------------------------------------------------------------------------
$ErrorActionPreference = 'Stop'
$argv = @($args | ForEach-Object { [string]$_ })
if ($argv.Count -lt 1 -or -not (Test-Path -LiteralPath $argv[0] -PathType Leaf)) { [Console]::Error.WriteLine("ERROR: steps file not found: $($argv[0])"); exit 2 }
$stepsFile = (Resolve-Path -LiteralPath $argv[0]).Path
$rest = @($argv | Select-Object -Skip 1)
$root = (Resolve-Path -LiteralPath ([IO.Path]::Combine($PSScriptRoot, '..', '..'))).Path
$name = [IO.Path]::GetFileNameWithoutExtension($stepsFile)
$example = [IO.Path]::GetFileName([IO.Path]::GetDirectoryName($stepsFile))
$lines = [IO.File]::ReadAllLines($stepsFile)
function Get-Meta([string]$Key) { foreach ($l in $lines) { if ($l.StartsWith("# ${Key}: ", [StringComparison]::Ordinal)) { return $l.Substring($Key.Length + 4) } }; return '' }
$steps = @($lines | Where-Object { $_ -notmatch '^#' -and $_ -notmatch '^\s*$' })

function Show-Usage {
    $out = @(
        'EXAMPLE', "  $example - ${name}: $(Get-Meta 'title')", '',
        'WHAT IT DOES', "  $(Get-Meta 'about')",
        '  Each step below is one toolkit script. This file only runs them in order',
        '  and stops at the first one that fails.', '',
        'USAGE', "  Linux/macOS   ./$name.sh [OPTIONS]", "  Windows       $name.bat [OPTIONS]", '',
        'OPTIONS',
        '  --profile VALUE     Configuration profile (kind, docker-desktop, aks, generic, onprem, airgap)',
        "  --namespace VALUE   Namespace of the example (default: the profile's DEMO_NAMESPACE)",
        "  --context VALUE     Kubernetes context (default: the profile's, else the current one)",
        '  --kubeconfig VALUE  Path to a kubeconfig file',
        '  --dry-run           Preview changes; scripts that only read run normally',
        '  --yes               Confirm deletions (needed by cleanup steps)',
        '  --from NUMBER       Start at this step (after fixing the cause of a failure)',
        '  --list              Show the steps and stop',
        '  --help, -h, /?      Show this help and stop', '',
        'STEPS')
    $n = 0
    foreach ($s in $steps) {
        $n++
        if ($s.StartsWith('? ')) { $out += ('  {0,2}. {1}   (optional: a failure does not stop the example)' -f $n, $s.Substring(2)) } else { $out += ('  {0,2}. {1}' -f $n, $s) }
    }
    $out += @('', 'EXIT CODES', '  0   every step succeeded', '  2   wrong option, or a deletion was not confirmed with --yes',
        '  N   the exit code of the step that failed (see the help of that script)', '',
        'MORE', "  $example/README.md explains the example. Every step has its own help:", '  scripts/42-testing/get-script-help.sh --name SCRIPT')
    foreach ($l in $out) { [Console]::Out.WriteLine($l) }
}
function Stop-Example([string]$Text, [int]$Code) { [Console]::Error.WriteLine("ERROR: $Text"); exit $Code }

$profileName = ''; $namespace = ''; $context = ''; $kubeconfig = ''; $dry = $false; $yes = $false; $from = '1'; $list = $false
$i = 0
while ($i -lt $rest.Count) {
    $a = $rest[$i]
    switch -CaseSensitive ($a) {
        { $_ -cin @('--help', '-h', '/?') } { Show-Usage; exit 0 }
        '--list' { $list = $true }
        '--dry-run' { $dry = $true }
        '--yes' { $yes = $true }
        { $_ -cin @('--profile', '--namespace', '--context', '--kubeconfig', '--from') } {
            if ($i + 1 -ge $rest.Count) { Stop-Example "$a needs a value. Try: $name.bat --help" 2 }
            $v = $rest[$i + 1]; $i++
            switch -CaseSensitive ($a) { '--profile' { $profileName = $v } '--namespace' { $namespace = $v } '--context' { $context = $v } '--kubeconfig' { $kubeconfig = $v } '--from' { $from = $v } }
        }
        default { Stop-Example "unknown option: $a. Try: $name.bat --help" 2 }
    }
    $i++
}
# Values are checked before anything runs.
if ($profileName -and $profileName -cnotmatch '^[a-z0-9-]+$') { Stop-Example "--profile may only contain a-z, 0-9 and '-'." 2 }
if ($namespace) {
    if ($namespace -cnotmatch '^[a-z0-9]([a-z0-9-]*[a-z0-9])?$') { Stop-Example "--namespace must be a Kubernetes name (a-z, 0-9, '-')." 2 }
    if ($namespace.Length -gt 63) { Stop-Example '--namespace is longer than 63 characters.' 2 }
}
if ($from -cnotmatch '^[0-9]+$') { Stop-Example '--from needs a step number.' 2 }
if ($kubeconfig -and -not (Test-Path -LiteralPath $kubeconfig -PathType Leaf)) { Stop-Example "kubeconfig file not found: $kubeconfig" 2 }

if ($list) {
    $n = 0
    foreach ($s in $steps) { $n++; [Console]::Out.WriteLine(('{0,2}. {1}' -f $n, $(if ($s.StartsWith('? ')) { $s.Substring(2) } else { $s }))) }
    exit 0
}
if ((Get-Meta 'confirm') -ceq 'yes' -and -not $yes -and -not $dry) { Stop-Example 'this step deletes what the example created. Preview it with --dry-run, or confirm with --yes.' 2 }

# The settings travel to every script through the environment, the same way
# the toolkit's own orchestration scripts pass them on.
if ($profileName) { $env:TK_PROFILE = $profileName }
if ($context) { $env:KUBE_CONTEXT = $context }
if ($kubeconfig) { $env:KUBECONFIG = $kubeconfig }
if ($dry) { $env:TK_DRY_RUN = '1' }
if ($yes) { $env:TK_ASSUME_YES = '1' }
if (-not $env:TK_DEMO) { $env:TK_DEMO = "example-$example" }

$map = @{}
foreach ($l in [IO.File]::ReadAllLines([IO.Path]::Combine($root, 'lib', 'common', 'script-map.tsv'))) { $c = $l.Split("`t"); if ($c.Count -ge 2) { $map[$c[0]] = $c[1] } }
$exe = (Get-Process -Id $PID).Path
[Console]::Out.WriteLine("EXAMPLE $example - ${name}: $(Get-Meta 'title')")
if ($dry) { [Console]::Out.WriteLine('DRY RUN: changes are only previewed.') }
$total = $steps.Count
$n = 0
foreach ($s in $steps) {
    $n++
    $optional = $false
    $line = $s
    if ($line.StartsWith('? ')) { $optional = $true; $line = $line.Substring(2) }
    if ($n -lt [int]$from) { continue }
    # Words are separated by single spaces. Placeholders:
    #   {NS}            "--namespace VALUE" when the step got --namespace
    #   {NS:option}     "--option VALUE" when the step got --namespace
    #   {LATEST:FOLDER} the newest sub-folder of FOLDER (backups carry a time stamp)
    $words = New-Object System.Collections.ArrayList
    foreach ($w in ($line -split ' ' | Where-Object { $_ })) {
        if ($w -ceq '{NS}') { if ($namespace) { [void]$words.Add('--namespace'); [void]$words.Add($namespace) } }
        elseif ($w -cmatch '^\{NS:([a-z-]+)\}$') { if ($namespace) { [void]$words.Add('--' + $Matches[1]); [void]$words.Add($namespace) } }
        elseif ($w -cmatch '^\{LATEST:(.+)\}$') {
            $folder = $Matches[1]
            $names = @()
            if (Test-Path -LiteralPath $folder -PathType Container) { $names = [string[]]@(Get-ChildItem -LiteralPath $folder -Directory | ForEach-Object { $_.Name }) }
            if ($names.Count -eq 0) { [Console]::Error.WriteLine("ERROR: nothing found in $folder. Run the setup step first, from the same folder."); exit 6 }
            [Array]::Sort($names, [StringComparer]::Ordinal)
            [void]$words.Add(($folder.TrimEnd('/', '\') + '/' + $names[$names.Count - 1]))
        }
        else { [void]$words.Add($w) }
    }
    $script = [string]$words[0]
    $scriptArgs = @($words | Select-Object -Skip 1)
    if (-not $map.ContainsKey($script)) { [Console]::Error.WriteLine("ERROR: unknown script in ${stepsFile}: $script"); exit 1 }
    [Console]::Out.WriteLine('')
    [Console]::Out.WriteLine(("--- [$n/$total] $script " + ($scriptArgs -join ' ')).TrimEnd())
    $path = [IO.Path]::Combine($root, $map[$script].Replace('/', [IO.Path]::DirectorySeparatorChar), "$script.ps1")
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & $exe -NoLogo -NoProfile -File $path @scriptArgs } finally { $ErrorActionPreference = $old }
    $rc = $LASTEXITCODE
    if ($null -eq $rc) { $rc = 0 }
    if ($rc -ne 0) {
        if ($optional) { [Console]::Out.WriteLine("(optional step ended with exit code $rc; the example continues)") }
        else {
            [Console]::Error.WriteLine('')
            [Console]::Error.WriteLine("STOPPED at step $n of ${total}: $script ended with exit code $rc.")
            [Console]::Error.WriteLine("Fix the cause (help: scripts\42-testing\get-script-help.bat --name $script), then continue with: $name.bat --from $n")
            exit $rc
        }
    }
}
[Console]::Out.WriteLine('')
[Console]::Out.WriteLine("DONE: $example - $name ($total steps).")
exit 0
