# =============================================================================
# Tk.Logs.ps1 - container logs: one pod, a label selector or a whole namespace.
#
# Mirrors lib/bash/tk-logs.sh and lib/common/tk-logfilter.awk. Values that look
# like credentials (Bearer tokens, JWTs, password=... pairs) are replaced with
# *** unless --no-mask is given.
# =============================================================================

function Get-TkLogLevelRe([string]$Level) {
    $err = '(^|[^a-z])(error|fatal|severe|critical|panic)([^a-z]|$)|exception|caused by:|^[ ' + "`t" + ']+at [a-z0-9_.$]+\('
    $warn = $err + '|(^|[^a-z])(warn|warning)([^a-z]|$)'
    $info = $warn + '|(^|[^a-z])info([^a-z]|$)'
    $l = ''
    if ($Level) { $l = $Level.ToUpperInvariant() }
    switch ($l) {
        'ERROR' { return $err }
        'FATAL' { return $err }
        'WARN' { return $warn }
        'WARNING' { return $warn }
        'INFO' { return $info }
        default { return '' }
    }
}

$script:TkMaskJwt = New-Object System.Text.RegularExpressions.Regex('eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]*')
$script:TkMaskBearer = New-Object System.Text.RegularExpressions.Regex('(bearer )[^ \t"'',;&]+', 'IgnoreCase')
$script:TkMaskPair = New-Object System.Text.RegularExpressions.Regex('((?:password|passwd|pwd|secret|token|api[_-]?key)["'']?[ \t]*[=:][ \t]*["'']?)[^ \t"'',;&]+', 'IgnoreCase')

function Hide-TkSecrets([string]$Line) {
    $Line = $script:TkMaskJwt.Replace($Line, 'eyJ***')
    $Line = $script:TkMaskBearer.Replace($Line, '$1***')
    $Line = $script:TkMaskPair.Replace($Line, '$1***')
    return $Line
}

# New-TkLogFilter : a hashtable with the compiled filters of the log options.
function New-TkLogFilter {
    $f = @{ Search = $null; Exclude = $null; Level = $null; Mask = (-not $global:TkOpt['no-mask']) }
    $opts = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    try {
        if ($global:TkOpt['search']) { $f.Search = New-Object System.Text.RegularExpressions.Regex([string]$global:TkOpt['search'], $opts) }
        if ($global:TkOpt['exclude']) { $f.Exclude = New-Object System.Text.RegularExpressions.Regex([string]$global:TkOpt['exclude'], $opts) }
    } catch { Stop-TkUsage "Invalid regular expression: $($_.Exception.Message)" }
    $lv = Get-TkLogLevelRe ([string]$global:TkOpt['severity'])
    if ($lv) { $f.Level = New-Object System.Text.RegularExpressions.Regex($lv, $opts) }
    return $f
}
# Select-TkLogLine FILTER LINE : the (masked) line, or $null when filtered out.
function Select-TkLogLine($F, [string]$Line) {
    if ($Line.EndsWith("`r")) { $Line = $Line.Substring(0, $Line.Length - 1) }
    if ($F.Search -and -not $F.Search.IsMatch($Line)) { return $null }
    if ($F.Exclude -and $F.Exclude.IsMatch($Line)) { return $null }
    if ($F.Level -and -not $F.Level.IsMatch($Line)) { return $null }
    if ($F.Mask) { return (Hide-TkSecrets $Line) }
    return $Line
}

# filter-lines [FILE] : verb for scripts that filter text read from a file.
function Invoke-TkFilterLines([string[]]$A) {
    $src = ''
    if ($A.Count -gt 0) { $src = $A[0] }
    $f = New-TkLogFilter
    if ($src) {
        if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { Stop-Tk $global:TkE.Args "Cannot read file: $src" }
        foreach ($line in [System.IO.File]::ReadAllLines((Resolve-Path -LiteralPath $src).ProviderPath)) {
            $o = Select-TkLogLine $f $line
            if ($null -ne $o) { Write-Output $o }
        }
    } else {
        foreach ($line in @($input)) {
            $o = Select-TkLogLine $f ([string]$line)
            if ($null -ne $o) { Write-Output $o }
        }
    }
}

function Get-TkLogFlags([bool]$Multi) {
    $o = $global:TkOpt
    $flags = New-Object System.Collections.ArrayList
    if ($o['previous']) { [void]$flags.Add('--previous') }
    # kubectl wants a Go duration; "1d" or a bare number are not valid there.
    if ($o['since']) { [void]$flags.Add("--since=$(ConvertTo-TkSeconds ([string]$o['since']))s") }
    if ($o['since-time']) { [void]$flags.Add("--since-time=$($o['since-time'])") }
    if ($o['tail'] -and "$($o['tail'])" -ne '0') { [void]$flags.Add("--tail=$($o['tail'])") }
    if ($o['timestamps']) { [void]$flags.Add('--timestamps') }
    if ($o['container']) { [void]$flags.Add('-c'); [void]$flags.Add([string]$o['container']) }
    elseif ($o['all-containers'] -or $Multi) { [void]$flags.Add('--all-containers=true') }
    if ($Multi) { [void]$flags.Add('--prefix') }
    return ,[string[]]$flags.ToArray([string])
}

# Invoke-TkTimedStream TOOL ARGS LIMIT ONLINE : run a tool, hand every output
# line to the script block, stop the tool after LIMIT seconds. Lines the script
# block writes go to the pipeline as they arrive. The exit code is left in
# $TkS.Rc (124 when the time limit was reached), so callers must not assign
# the result of this function.
function Invoke-TkTimedStream {
    param([string]$Tool, [string[]]$ArgList, [int]$Limit, [scriptblock]$OnLine)
    $cmd = Get-Command -Name $Tool -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) { Write-TkErr "${Tool}: command not found"; $global:TkS.Rc = 127; return }
    $quoted = foreach ($a in $ArgList) { if ($a -match '[\s]' -or $a -eq '') { '"' + $a + '"' } else { $a } }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $cmd.Source
    $psi.Arguments = ($quoted -join ' ')
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true
    Write-TkDebug ("run: $Tool " + $psi.Arguments)
    $p = [System.Diagnostics.Process]::Start($psi)
    $deadline = [DateTime]::UtcNow.AddSeconds($Limit)
    $timedOut = $false
    try {
        $task = $p.StandardOutput.ReadLineAsync()
        while ($true) {
            if ($task.Wait(250)) {
                $line = $task.Result
                if ($null -eq $line) { break }
                & $OnLine $line
                $task = $p.StandardOutput.ReadLineAsync()
            }
            if ($Limit -gt 0 -and [DateTime]::UtcNow -gt $deadline) { $timedOut = $true; break }
        }
    } finally {
        if (-not $p.HasExited) { try { $p.Kill() } catch { Write-TkDebug 'process already ended' } }
    }
    $p.WaitForExit()
    if ($timedOut) { $global:TkS.Rc = 124 } else { $global:TkS.Rc = $p.ExitCode }
}

# Get-TkLogPods KIND VALUE : names of the pods to read. Stops the script when
# the pods cannot be listed.
function Get-TkLogPods([string]$Kind, [string]$Value) {
    $max = 20
    if ($global:TkOpt['max-pods']) { $max = [int]$global:TkOpt['max-pods'] }
    $tpl = '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}'
    $names = @()
    $global:TkS.Rc = 0
    switch ($Kind) {
        'pod' { $names = @($Value) }
        'selector' { $out = Invoke-TkProbe @('tpl', $tpl, 'pods', "--selector=$Value"); $names = @($out -split "`n" | Where-Object { $_ -ne '' }) }
        'all' { $out = Invoke-TkProbe @('tpl', $tpl, 'pods'); $names = @($out -split "`n" | Where-Object { $_ -ne '' }) }
        default { Stop-Tk $global:TkE.General "Library error: unknown log target '$Kind'." }
    }
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
    if ($names.Count -eq 0) { Write-TkErr "No pods matched in namespace '$(Get-TkNsLabel)'. Nothing to show." }
    if ($names.Count -gt $max) { Invoke-TkWarn @("$($names.Count) pods matched; reading the first $max only (raise --max-pods to read more).") }
    return $names
}

# logs-export DIR KIND [VALUE] : see tk_logs_export in the Bash library.
function Invoke-TkLogsExport([string[]]$A) {
    $dir = $A[0]; $kind = $A[1]; $value = ''
    if ($A.Count -gt 2) { $value = $A[2] }
    $max = 20
    if ($global:TkOpt['max-pods']) { $max = [int]$global:TkOpt['max-pods'] }
    try { [void](New-Item -ItemType Directory -Force -Path $dir -ErrorAction Stop) } catch { Stop-Tk $global:TkE.Args "Cannot create the folder: $dir" }
    $flags = Get-TkLogFlags $true
    $filter = New-TkLogFilter
    $names = @(Get-TkLogPods $kind $value)
    $rows = New-Object System.Collections.ArrayList
    $n = 0
    foreach ($p in $names) {
        $n++
        if ($n -gt $max) { break }
        $lines = @(Invoke-TkKube $true 0 $false (@('logs', $p) + $flags))
        if ($global:TkS.Rc -ne 0) {
            [void]$rows.Add("$p`t0`t`tno logs: $(([string]$global:TkS.Err -split "`n")[0])")
            continue
        }
        $kept = New-Object System.Collections.ArrayList
        foreach ($l in $lines) { $o = Select-TkLogLine $filter ([string]$l); if ($null -ne $o) { [void]$kept.Add($o) } }
        $file = "$dir/$p.log"
        $text = ''
        if ($kept.Count -gt 0) { $text = ($kept -join "`n") + "`n" }
        Set-TkFileText $file $text
        [void]$rows.Add("$p`t$($kept.Count)`t$file`tsaved")
    }
    Format-TkRows 'POD,LINES,FILE,STATUS' @($rows)
    Write-TkErr 'Log files can contain personal or confidential data. Review them before sharing.'
}

# logs KIND [VALUE] : see tk_logs in the Bash library.
function Invoke-TkLogs([string[]]$A) {
    $kind = $A[0]; $value = ''
    if ($A.Count -gt 1) { $value = $A[1] }
    $max = 20
    if ($global:TkOpt['max-pods']) { $max = [int]$global:TkOpt['max-pods'] }
    $multi = ($kind -ne 'pod')
    Invoke-TkConflict @('previous', 'follow')
    $flags = Get-TkLogFlags $multi
    $filter = New-TkLogFilter
    # ---- follow ----------------------------------------------------------------------
    if ($global:TkOpt['follow']) {
        $limit = 1800
        if ($global:TkOpt['timeout']) { $limit = [int]$global:TkOpt['timeout'] }
        switch ($kind) {
            'pod' { $full = Get-TkKubeArgs $true 1 (@('logs', $value) + $flags + @('--follow')) }
            'selector' { $full = Get-TkKubeArgs $true 1 (@('logs', "--selector=$value", "--max-log-requests=$max") + $flags + @('--follow')) }
            default { Stop-Tk $global:TkE.Args '--follow needs one pod or a label selector. Use follow-logs with --pod or --selector.' }
        }
        Write-TkErr "Following logs. Stops after ${limit}s or when you press Ctrl+C."
        Invoke-TkTimedStream 'kubectl' $full $limit { param($l) $o = Select-TkLogLine $filter $l; if ($null -ne $o) { Write-Output $o } }
        $rc = $global:TkS.Rc
        if ($rc -eq 124) { Write-TkErr "Time limit of ${limit}s reached. Stopped following."; return }
        if ($rc -ne 0) { Stop-Tk $global:TkE.General "kubectl logs stopped with exit code $rc." }
        return
    }
    # ---- which pods --------------------------------------------------------------------
    $names = @(Get-TkLogPods $kind $value)
    $total = $names.Count
    # ---- read ----------------------------------------------------------------------------
    $raw = New-Object System.Collections.ArrayList
    $failed = 0; $n = 0
    foreach ($p in $names) {
        $n++
        if ($n -gt $max) { break }
        $lines = @(Invoke-TkKube $true 0 $false (@('logs', $p) + $flags))
        if ($global:TkS.Rc -ne 0) {
            $e = [string]$global:TkS.Err
            if (-not $multi) {
                if ($e) { Write-TkErr $e }
                if ($e -match 'previous terminated container') { Write-TkErr 'This container has not restarted, so there are no previous logs. Run without --previous.' }
                elseif ($e -match 'is waiting to start|ContainerCreating|PodInitializing') { Write-TkErr 'The container has not started yet, so it has no logs. See get-pod-events for the reason.' }
                elseif ($e -match 'a container name must be specified') { Write-TkErr 'The pod has several containers. Add --container NAME or --all-containers.' }
                Write-TkKubeHint $global:TkS.Class
                exit $global:TkS.Class
            }
            $failed++
            Invoke-TkWarn @("No logs from pod ${p}: $(($e -split "`n")[0])")
            continue
        }
        foreach ($l in $lines) { [void]$raw.Add([string]$l) }
    }
    # ---- filter and print ------------------------------------------------------------------
    $kept = New-Object System.Collections.ArrayList
    foreach ($l in $raw) {
        $o = Select-TkLogLine $filter $l
        if ($null -ne $o) { [void]$kept.Add($o) }
    }
    if ($global:TkOpt['output'] -eq 'json') {
        Write-Output '{'
        Write-Output "  `"script`": $(ConvertTo-TkJsonString $global:TkS.Meta.Name),"
        Write-Output "  `"version`": $(ConvertTo-TkJsonString $global:TkVersion),"
        Write-Output "  `"timestamp`": $(ConvertTo-TkJsonString (Get-TkNowIso)),"
        Write-Output "  `"context`": $(ConvertTo-TkJsonString (Get-TkContextName)),"
        Write-Output "  `"namespace`": $(ConvertTo-TkJsonString (Get-TkNsLabel)),"
        Write-Output '  "status": "OK",'
        Write-Output "  `"pods_matched`": $total,"
        Write-Output "  `"pods_without_logs`": $failed,"
        Write-Output '  "lines": ['
        for ($i = 0; $i -lt $kept.Count; $i++) {
            $comma = ','
            if ($i -eq $kept.Count - 1) { $comma = '' }
            Write-Output ('    ' + (ConvertTo-TkJsonString $kept[$i]) + $comma)
        }
        Write-Output '  ]'
        Write-Output '}'
    } else {
        foreach ($l in $kept) { Write-Output $l }
    }
}
