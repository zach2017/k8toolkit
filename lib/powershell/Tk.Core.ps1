# =============================================================================
# Tk.Core.ps1 - logging, exit codes, temporary files, running native tools.
# =============================================================================

$global:TkVersion = '1.0.0'
$global:TkOpt = @{}
$global:TkS = @{
    ArgNames = New-Object System.Collections.ArrayList
    Args = @{}; Positional = @(); AllowPositional = $false
    Rc = 0; Err = ''; Class = 1; Warnings = 0
    TmpDir = ''; TmpSeq = 0; CtxCache = ''; NsCache = ''; HelmMajor = ''
    Cfg = @{}; CfgSrc = @{}; CfgKeys = New-Object System.Collections.ArrayList
    ProfileName = ''; ProfileFile = ''; LogLevel = 'INFO'; Color = $false
    Meta = @{}; Help = ''
    R = @{}
    Steps = @{ State = ''; Started = $false; Stopped = $false; Done = 0; Skipped = 0 }
}
$global:TkE = @{
    Ok = 0; General = 1; Args = 2; Dep = 3; Cluster = 4; Perm = 5; NotFound = 6; Timeout = 7
    Validation = 8; Deploy = 9; Auth = 10; Network = 11; Tls = 12; Helm = 13; Config = 14
    Health = 15; Unsupported = 16; Conflict = 17; Cancel = 18; Partial = 19; Warning = 20
    Interrupted = 130
}
try {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [Console]::OutputEncoding = $utf8
    $global:OutputEncoding = $utf8
} catch { }

function Initialize-TkColor {
    $c = $false
    try {
        if (-not [Console]::IsErrorRedirected -and -not $env:NO_COLOR -and -not $global:TkOpt['no-color'] -and $env:TERM -ne 'dumb') { $c = $true }
    } catch { $c = $false }
    $global:TkS.Color = $c
}
function Get-TkLevelNum([string]$Level) {
    switch ($Level.ToUpperInvariant()) { 'DEBUG' { 10 } 'INFO' { 20 } 'WARN' { 30 } 'WARNING' { 30 } 'ERROR' { 40 } default { 20 } }
}
# Progress and diagnostics always go to standard error.
function Write-TkErr([string]$Text) { [Console]::Error.WriteLine($Text) }
function Write-TkLog([string]$Level, [string]$Text) {
    if ((Get-TkLevelNum $Level) -lt (Get-TkLevelNum $global:TkS.LogLevel)) { return }
    $esc = [char]27; $on = ''; $off = ''
    if ($global:TkS.Color) {
        $off = "$esc[0m"
        switch ($Level) { 'ERROR' { $on = "$esc[31m" } 'WARN' { $on = "$esc[33m" } 'DEBUG' { $on = "$esc[2m" } default { $off = '' } }
    }
    Write-TkErr ('{0}{1,-5}{2} {3}' -f $on, $Level, $off, $Text)
}
function Write-TkDebug([string]$Text) { Write-TkLog 'DEBUG' $Text }
function Stop-Tk([int]$Code, [string]$Text) {
    Write-TkLog 'ERROR' $Text
    exit $Code
}
# --- Verbs: messages ---------------------------------------------------------------
function Invoke-TkNote([string[]]$A) { Write-TkErr ($A -join ' ') }
function Invoke-TkSay([string[]]$A) { Write-Output ($A -join ' ') }
function Invoke-TkInfo([string[]]$A) { Write-TkLog 'INFO' ($A -join ' ') }
function Invoke-TkWarn([string[]]$A) { Write-TkLog 'WARN' ($A -join ' '); $global:TkS.Warnings++ }
function Invoke-TkHeading([string[]]$A) { $t = $A -join ' '; Write-Output ''; Write-Output $t; Write-Output ('-' * $t.Length) }
function Invoke-TkFail([string[]]$A) { Stop-Tk ([int]$A[0]) (($A | Select-Object -Skip 1) -join ' ') }

# --- Temporary files: private directory, removed on exit ---------------------------
function Get-TkTmpDir {
    if (-not $global:TkS.TmpDir -or -not (Test-Path -LiteralPath $global:TkS.TmpDir)) {
        $d = [IO.Path]::Combine([IO.Path]::GetTempPath(), ('tk.' + [Guid]::NewGuid().ToString('N').Substring(0, 12)))
        [void][IO.Directory]::CreateDirectory($d)
        if ($IsLinux -or $IsMacOS) { & chmod 700 $d 2>$null }
        $global:TkS.TmpDir = $d
    }
    return $global:TkS.TmpDir
}
function New-TkTmpFile([string]$Name = 'tmp') {
    $global:TkS.TmpSeq++
    $f = [IO.Path]::Combine((Get-TkTmpDir), "$Name.$($global:TkS.TmpSeq)")
    [IO.File]::WriteAllText($f, '')
    return $f
}
function Remove-TkTmp {
    if ($global:TkS.TmpDir -and (Test-Path -LiteralPath $global:TkS.TmpDir)) {
        Remove-Item -LiteralPath $global:TkS.TmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    $global:TkS.TmpDir = ''
}
function Set-TkFileText([string]$Path, [string]$Text) {
    [IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

# --- Small helpers -------------------------------------------------------------------
function Test-TkHas([string]$Tool) { return [bool](Get-Command -Name $Tool -CommandType Application -ErrorAction SilentlyContinue) }
# Get-TkExe TOOL : the full path of a program. Tools are always started by
# path, never by bare name: Windows PowerShell 5.1 defines aliases such as
# curl (Invoke-WebRequest) and diff (Compare-Object) that would win otherwise.
function Get-TkExe([string]$Tool) {
    $c = @(Get-Command -Name $Tool -CommandType Application -ErrorAction SilentlyContinue)
    if ($c.Count -gt 0) { return $c[0].Path }
    return $Tool
}
function ConvertTo-TkIso([long]$Epoch) { return ([DateTime]'1970-01-01T00:00:00Z').ToUniversalTime().AddSeconds($Epoch).ToString('yyyy-MM-ddTHH:mm:ssZ') }
# Get-TkCutoffIso DURATION : the time DURATION ago, as an ISO string.
function Get-TkCutoffIso([string]$Duration) {
    $secs = 0
    try { $secs = [long](ConvertTo-TkSeconds $Duration) } catch { $secs = 0 }
    return (ConvertTo-TkIso ([long](Get-TkNowEpoch) - $secs))
}
function Get-TkNowIso { if ($env:TK_NOW_ISO) { return $env:TK_NOW_ISO }; return [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ') }
function Get-TkNowEpoch {
    if ($env:TK_NOW_EPOCH) { return [long]$env:TK_NOW_EPOCH }
    return [long]([DateTime]::UtcNow - (New-Object DateTime 1970, 1, 1, 0, 0, 0, ([DateTimeKind]::Utc))).TotalSeconds
}
function Get-TkStamp { return [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') }
function Get-TkOs { if ($IsLinux) { 'linux' } elseif ($IsMacOS) { 'macos' } else { 'windows' } }
function Get-TkArch {
    $a = $env:PROCESSOR_ARCHITECTURE
    if (-not $a) { try { $a = [string][System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture } catch { $a = 'unknown' } }
    switch -Regex ($a) { '^(AMD64|X64)$' { 'amd64' } '^(ARM64|Arm64)$' { 'arm64' } default { $a.ToLowerInvariant() } }
}
function ConvertTo-TkJsonString([string]$Text) {
    if ($null -eq $Text) { $Text = '' }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    foreach ($ch in $Text.ToCharArray()) {
        $code = [int]$ch
        if ($ch -eq '\') { [void]$sb.Append('\\') }
        elseif ($ch -eq '"') { [void]$sb.Append('\"') }
        elseif ($code -eq 9) { [void]$sb.Append('\t') }
        elseif ($code -eq 10) { [void]$sb.Append('\n') }
        elseif ($code -eq 13) { [void]$sb.Append('\r') }
        elseif ($code -lt 32) { }
        else { [void]$sb.Append($ch) }
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}
function ConvertTo-TkHtml([string]$Text) {
    if ($null -eq $Text) { return '' }
    return $Text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;').Replace("'", '&#39;')
}
function Test-TkSecretKey([string]$Name) {
    return ($Name.ToUpperInvariant().Replace('-', '_') -match 'PASSWORD|SECRET|TOKEN|CREDENTIAL|PRIVATE|APIKEY|API_KEY|CLIENT_KEY|_KEY$')
}
function ConvertTo-TkSeconds([string]$Value) {
    if ($Value -cmatch '^[0-9]+$') { return $Value }
    if ($Value -cnotmatch '^([0-9]+[smhd])+$') { return $Value }
    $total = 0
    foreach ($m in [regex]::Matches($Value, '([0-9]+)([smhd])')) {
        $n = [int]$m.Groups[1].Value
        switch ($m.Groups[2].Value) { 's' { $total += $n } 'm' { $total += $n * 60 } 'h' { $total += $n * 3600 } 'd' { $total += $n * 86400 } }
    }
    return [string]$total
}
function Get-TkSha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }

# --- Running native tools ------------------------------------------------------------
# Invoke-TkNative TOOL ARGS [-StdIn TEXT]
# Runs a tool and returns @{ ExitCode; StdOut (string); StdErr (string) }.
function Invoke-TkNative {
    param([string]$Tool, [string[]]$ArgList = @(), [string]$StdIn = $null)
    Write-TkDebug ("run: $Tool " + ($ArgList -join ' '))
    $result = @{ ExitCode = 0; StdOut = ''; StdErr = '' }
    if (-not (Test-TkHas $Tool)) {
        $result.ExitCode = 127; $result.StdErr = "${Tool}: command not found"
        return $result
    }
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $exe = Get-TkExe $Tool
        if ($null -ne $StdIn -and $StdIn -ne '') { $all = $StdIn | & $exe @ArgList 2>&1 }
        else { $all = & $exe @ArgList 2>&1 }
        $result.ExitCode = $LASTEXITCODE
        $o = New-Object System.Collections.ArrayList; $e = New-Object System.Collections.ArrayList
        foreach ($item in @($all)) {
            if ($item -is [System.Management.Automation.ErrorRecord]) { [void]$e.Add($item.Exception.Message) }
            elseif ($null -ne $item) { [void]$o.Add([string]$item) }
        }
        $result.StdOut = ($o -join "`n")
        $result.StdErr = ($e -join "`n").TrimEnd()
    } finally { $ErrorActionPreference = $old }
    if ($null -eq $result.ExitCode) { $result.ExitCode = 0 }
    return $result
}
# Invoke-TkNativeStream TOOL ARGS : run a tool attached to the console (logs
# --follow, exec, port-forward). Nothing is captured; the exit code is stored
# in $TkS.Rc. Callers must not assign or pipe the result.
function Invoke-TkNativeStream {
    param([string]$Tool, [string[]]$ArgList = @())
    Write-TkDebug ("run: $Tool " + ($ArgList -join ' '))
    if (-not (Test-TkHas $Tool)) { Write-TkErr "${Tool}: command not found"; $global:TkS.Rc = 127; return }
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $exe = Get-TkExe $Tool
    try { & $exe @ArgList } finally { $ErrorActionPreference = $old }
    $global:TkS.Rc = $LASTEXITCODE
    if ($null -eq $global:TkS.Rc) { $global:TkS.Rc = 0 }
}
function Get-TkInstallHint([string]$Tool) {
    switch ($Tool) {
        'kubectl' { 'https://kubernetes.io/docs/tasks/tools/' }
        'helm' { 'https://helm.sh/docs/intro/install/' }
        'docker' { 'https://docs.docker.com/get-started/get-docker/' }
        'kind' { 'https://kind.sigs.k8s.io/docs/user/quick-start/#installation' }
        'az' { 'https://learn.microsoft.com/cli/azure/install-azure-cli' }
        'kubelogin' { 'https://azure.github.io/kubelogin/install.html' }
        'istioctl' { 'https://istio.io/latest/docs/setup/additional-setup/download-istio-release/' }
        'jq' { 'https://jqlang.org/download/' }
        'yq' { 'https://github.com/mikefarah/yq#install' }
        'openssl' { 'https://www.openssl.org/source/' }
        'curl' { 'https://curl.se/download.html' }
        'java' { 'https://adoptium.net/temurin/releases/?version=25' }
        'keytool' { 'https://adoptium.net/temurin/releases/?version=25' }
        'mvn' { 'https://maven.apache.org/install.html (or use the bundled mvnw.cmd wrapper)' }
        'git' { 'https://git-scm.com/downloads' }
        'python3' { 'https://www.python.org/downloads/' }
        default { 'see docs/03-Tool-Installation.md' }
    }
}
# jq is only needed by the Bash scripts; PowerShell parses JSON natively.
function Invoke-TkNeed([string[]]$A) {
    $missing = @()
    foreach ($t in $A) {
        if (-not $t -or $t -eq 'jq') { continue }
        if ($t -eq 'python3' -and (Test-TkHas 'python')) { continue }
        if (-not (Test-TkHas $t)) { $missing += $t }
    }
    if ($missing.Count -gt 0) {
        foreach ($t in $missing) { Write-TkLog 'ERROR' "Required tool not found on PATH: $t  (install: $(Get-TkInstallHint $t))" }
        Write-TkErr 'Run check-prerequisites to see everything this toolkit needs.'
        exit $global:TkE.Dep
    }
}

# --- Confirmation for destructive work -------------------------------------------------
function Test-TkInteractive {
    if ($global:TkOpt['non-interactive']) { return $false }
    try { if ([Console]::IsInputRedirected) { return $false } } catch { return $false }
    return [Environment]::UserInteractive
}
function Invoke-TkConfirm([string[]]$A) {
    $prompt = $A -join ' '
    if ($global:TkOpt['dry-run']) { return }
    if ($global:TkOpt['yes']) { Write-TkDebug 'Confirmation skipped because --yes was given.'; return }
    if (-not (Test-TkInteractive)) {
        Stop-Tk $global:TkE.Args "$prompt This needs confirmation. Re-run with --yes to authorize it (or --dry-run to preview)."
    }
    [Console]::Error.Write("$prompt [y/N]: ")
    $answer = [Console]::In.ReadLine()
    if ($answer -match '^(y|yes)$') { return }
    Stop-Tk $global:TkE.Cancel 'Cancelled. Nothing was changed.'
}
function Invoke-TkConfirmName([string[]]$A) {
    $name = $A[0]; $prompt = ($A | Select-Object -Skip 1) -join ' '
    if ($global:TkOpt['dry-run'] -or $global:TkOpt['yes']) { return }
    if (-not (Test-TkInteractive)) {
        Stop-Tk $global:TkE.Args "$prompt This needs confirmation. Re-run with --yes to authorize it (or --dry-run to preview)."
    }
    Write-TkErr $prompt
    [Console]::Error.Write("Type the name `"$name`" to continue: ")
    $answer = [Console]::In.ReadLine()
    if ($answer -ceq $name) { return }
    Stop-Tk $global:TkE.Cancel 'Cancelled. Nothing was changed.'
}

# --- Verbs: external commands ----------------------------------------------------------
function Get-TkToolClass([string]$Tool) {
    switch ($Tool) { 'helm' { $global:TkE.Helm } 'openssl' { $global:TkE.Tls } 'keytool' { $global:TkE.Tls } default { $global:TkE.General } }
}
# run TOOL ARGS... : run a tool, stop on failure.
function Invoke-TkRunCmd([string[]]$A) {
    $tool = $A[0]; $rest = @($A | Select-Object -Skip 1)
    $r = Invoke-TkNative $tool $rest
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.StdErr -ne '') { Write-TkErr $r.StdErr }
    if ($r.ExitCode -ne 0) {
        if ($r.ExitCode -eq 127) { exit $global:TkE.Dep }
        Stop-Tk (Get-TkToolClass $tool) "Command failed (exit $($r.ExitCode)): $tool"
    }
}
# try TOOL ARGS... : run a tool, never stop; exit code kept in $TkS.Rc.
function Invoke-TkTry([string[]]$A) {
    $r = Invoke-TkNative $A[0] @($A | Select-Object -Skip 1)
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.StdErr -ne '') { Write-TkErr $r.StdErr }
    $global:TkS.Rc = $r.ExitCode
}
# stream TOOL ARGS... : run an interactive or long-running tool on the console.
function Invoke-TkStream([string[]]$A) {
    Invoke-TkNativeStream $A[0] @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Rc -eq 127) { exit $global:TkE.Dep }
        Stop-Tk (Get-TkToolClass $A[0]) "Command failed (exit $($global:TkS.Rc)): $($A[0])"
    }
}
# exec TOOL ARGS... : a changing command without a real dry run (preview only).
function Invoke-TkExec([string[]]$A) {
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
        Write-TkErr ('  ' + ($A -join ' '))
        return
    }
    Invoke-TkRunCmd $A
}
