# =============================================================================
# Tk.Platform.ps1 - helpers for the platform components (see tk-platform.sh):
#   istioctl queries, Keycloak administration (through the helper script inside
#   the Keycloak pod), PostgreSQL (psql inside the database pod) and Prometheus
#   queries (through the API server, or a direct address).
#
# Secrets travel on standard input, never on a command line or into logs.
# Read functions never stop the script: they set $TkS.Rc / .Err / .Class.
# Test seams (automated tests only): $env:TK_TEST_PEXEC, $env:TK_TEST_KC_HELPER, $env:TK_TEST_PSQL.
# =============================================================================

# Invoke-TkNativeIn TOOL ARGS TEXT : run a tool with TEXT on standard input,
# encoded as UTF-8 (Windows PowerShell would otherwise send ASCII).
function Invoke-TkNativeIn([string]$Tool, [string[]]$ArgList, [string]$Text) {
    $result = @{ ExitCode = 0; StdOut = ''; StdErr = '' }
    if (-not (Test-TkHas $Tool) -and -not (Test-Path -LiteralPath $Tool -PathType Leaf)) {
        $result.ExitCode = 127; $result.StdErr = "${Tool}: command not found"
        return $result
    }
    $old = $ErrorActionPreference; $oldEnc = $OutputEncoding
    $ErrorActionPreference = 'Continue'
    $OutputEncoding = New-Object System.Text.UTF8Encoding $false
    try {
        $exe = Get-TkExe $Tool
        if ($Text -ne '') { $all = $Text | & $exe @ArgList 2>&1 } else { $all = '' | & $exe @ArgList 2>&1 }
        $result.ExitCode = $LASTEXITCODE
        $o = New-Object System.Collections.ArrayList; $e = New-Object System.Collections.ArrayList
        foreach ($item in @($all)) {
            if ($item -is [System.Management.Automation.ErrorRecord]) { [void]$e.Add($item.Exception.Message) }
            elseif ($null -ne $item) { [void]$o.Add([string]$item) }
        }
        $result.StdOut = ($o -join "`n")
        $result.StdErr = ($e -join "`n").TrimEnd()
    } finally { $ErrorActionPreference = $old; $OutputEncoding = $oldEnc }
    if ($null -eq $result.ExitCode) { $result.ExitCode = 0 }
    return $result
}

# Invoke-TkPexec NS TARGET CONTAINER INTEXT COMMAND : kubectl exec into a workload.
# CONTAINER may be empty (the pod's default container).
function Invoke-TkPexec([string]$Ns, [string]$Target, [string]$Container, [string]$InText, [string[]]$Cmd) {
    if ($env:TK_TEST_PEXEC) {
        # Automated tests only: a local program plays the part of the pod.
        $c = if ($Container) { $Container } else { '-' }
        $r = Invoke-TkNativeIn $env:TK_TEST_PEXEC (@($Ns, $Target, $c) + $Cmd) $InText
        $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
        if ($r.ExitCode -ne 0) { $global:TkS.Class = $global:TkE.Health }
        return $r.StdOut
    }
    $a = @('exec', "--namespace=$Ns")
    if ($InText -ne '') { $a += '--stdin' }
    $a += $Target
    if ($Container) { $a += "--container=$Container" }
    $a += '--'
    $a += $Cmd
    $full = Get-TkKubeArgs $false 2 $a
    Write-TkDebug ('run: kubectl ' + ($full -join ' ') + $(if ($InText -ne '') { ' (standard input from memory)' } else { '' }))
    $r = Invoke-TkNativeIn 'kubectl' $full $InText
    $global:TkS.Rc = $r.ExitCode
    $global:TkS.Err = (@($r.StdErr -split "`n" | Where-Object { $_ -notmatch '^Defaulted container' }) -join "`n").TrimEnd()
    if ($r.ExitCode -ne 0) {
        if ($global:TkS.Err -match 'command terminated with exit code') { $global:TkS.Class = $global:TkE.Health }
        else {
            $global:TkS.Class = Get-TkKubeClass $global:TkS.Err
            if ($r.ExitCode -eq 127) { $global:TkS.Class = $global:TkE.Dep }
        }
    }
    return $r.StdOut
}

# ConvertFrom-TkJson TEXT : like ConvertFrom-Json, but time stamps stay text
# (PowerShell 7 would turn them into DateTime values and print them in the
# local format). Read such values with Get-TkJsonText.
function ConvertFrom-TkJson([string]$Text) {
    $safe = [regex]::Replace($Text, '"(\d{4}-\d{2}-\d{2}T[^"]*)"', '"@@$1"')
    return ($safe | ConvertFrom-Json)
}
function Get-TkJsonText($Value) {
    if ($null -eq $Value) { return '' }
    $t = [string]$Value
    if ($t.StartsWith('@@')) { return $t.Substring(2) }
    return $t
}

function Stop-TkPlatform([string]$What) {
    if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
    $c = $global:TkS.Class
    if ($c -eq $global:TkE.Auth) { Write-TkErr "HINT: $What refused the sign-in. Check the administrator Secret and run the matching check-*-admin-access script." }
    elseif ($c -eq $global:TkE.NotFound) { Write-TkErr "HINT: ${What}: nothing with that name was found. Check the names, the realm or database, and the --namespace." }
    elseif ($c -eq $global:TkE.Health -or $c -eq $global:TkE.General) { Write-TkErr "HINT: $What reported an error. Read the message above; the component's logs usually say more." }
    else { Write-TkKubeHint $c }
    exit $c
}

# Get-TkSecretText FILE SECRETREF KEY PROMPT : a secret value from FILE, else
# from the Kubernetes Secret SECRETREF (NAMESPACE/NAME) key KEY, else from a
# hidden prompt.
function Get-TkSecretText([string]$File, [string]$Ref, [string]$Key, [string]$Prompt) {
    if ($File) { return (Get-TkSecretFromFile $File) }
    if ($Ref) {
        if ($Ref -notmatch '^[^/]+/[^/]+$') { Stop-Tk $global:TkE.Args "A Secret reference must look like NAMESPACE/NAME (got '$Ref')." }
        if (-not $Key) { Stop-Tk $global:TkE.Args 'A key inside the Secret is required.' }
        $parts = $Ref -split '/', 2
        $tf = New-TkTmpFile 'tpl'
        Set-TkFileText $tf ('{{with index .data "' + $Key + '"}}{{. | base64decode}}{{end}}')
        $v = (Invoke-TkKube $false 0 $false @('get', 'secret', $parts[1], "--namespace=$($parts[0])", '-o', "go-template-file=$tf")) -join "`n"
        if ($global:TkS.Rc -ne 0) {
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            Write-TkKubeHint $global:TkS.Class
            exit $global:TkS.Class
        }
        if (-not $v) { Stop-Tk $global:TkE.NotFound "Secret $Ref has no key '$Key' (or the value is empty)." }
        return $v
    }
    return (Get-TkSecretValue '' $Prompt)
}

# --- istioctl ------------------------------------------------------------------------
function Invoke-TkIc([string[]]$A) {
    $full = @()
    if ($global:TkOpt['kubeconfig']) { $full += "--kubeconfig=$($global:TkOpt['kubeconfig'])" }
    if ($global:TkOpt['context']) { $full += "--context=$($global:TkOpt['context'])" }
    $full += "--istioNamespace=$(Get-TkCfg 'ISTIO_NAMESPACE' 'istio-system')"
    $full += @($A)
    $r = Invoke-TkNative 'istioctl' $full
    $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
    if ($r.ExitCode -eq 127) { $global:TkS.Class = $global:TkE.Dep }
    elseif ($r.ExitCode -ne 0) { $global:TkS.Class = Get-TkKubeClass $r.StdErr }
    return $r.StdOut
}

# --- Keycloak ----------------------------------------------------------------------------
function Invoke-TkKcExec([string]$Ns, [string]$InText, [string[]]$HelperArgs) {
    $out = ''
    if ($env:TK_TEST_KC_HELPER) {
        $r = Invoke-TkNativeIn $env:TK_TEST_KC_HELPER $HelperArgs $InText
        $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr; $global:TkS.Class = $global:TkE.Health
        $out = $r.StdOut
    } else {
        $out = Invoke-TkPexec $Ns (Get-TkCfg 'KEYCLOAK_WORKLOAD' 'statefulset/keycloak') 'keycloak' $InText (@('/opt/toolkit/bin/kc-admin.sh') + $HelperArgs)
    }
    if ($global:TkS.Rc -ne 0 -and $global:TkS.Class -eq $global:TkE.Health) {
        $e = [string]$global:TkS.Err
        switch ($global:TkS.Rc) {
            10 { $global:TkS.Class = $global:TkE.Auth }
            6 { $global:TkS.Class = $global:TkE.NotFound }
            2 { $global:TkS.Class = $global:TkE.Args }
            default {
                if ($e -cmatch 'not found|Not Found|404') { $global:TkS.Class = $global:TkE.NotFound }
                elseif ($e -cmatch '409|Conflict|already exists') { $global:TkS.Class = $global:TkE.Conflict }
                elseif ($e -cmatch '401|Unauthorized|invalid_grant') { $global:TkS.Class = $global:TkE.Auth }
                elseif ($e -cmatch '403|Forbidden') { $global:TkS.Class = $global:TkE.Perm }
                else { $global:TkS.Class = $global:TkE.General }
            }
        }
    }
    return $out
}
function Invoke-TkKc([string[]]$A) {
    return (Invoke-TkKcExec $A[0] '' @($A | Select-Object -Skip 1))
}
function Invoke-TkKcTable([string[]]$A) {
    $out = Invoke-TkKcExec $A[0] '' (@('get') + @($A | Select-Object -Skip 2) + @('--fields', $A[1], '--format', 'csv', '--noquotes'))
    if ($global:TkS.Rc -ne 0) { return '' }
    return $out.Replace(',', "`t")
}
function Invoke-TkKcRun([string[]]$A) {
    $rest = @($A | Select-Object -Skip 1)
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:'
        Write-TkErr ('  kcadm.sh ' + ($rest -join ' '))
        return
    }
    $out = Invoke-TkKcExec $A[0] '' $rest
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'Keycloak' }
    if ($global:TkS.Err) { Write-TkDebug "keycloak: $($global:TkS.Err)" }
    if ($out -ne '') { Write-Output ($out -split "`n") }
}
function Invoke-TkKcSecret([string[]]$A) {
    $rest = @($A | Select-Object -Skip 4)
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:'
        Write-TkErr ('  kc-admin.sh ' + ($rest -join ' ') + '   (the secret value is sent on standard input and never shown)')
        return
    }
    $secret = Get-TkSecretText $A[1] $A[2] $A[3] 'New secret value'
    $out = Invoke-TkKcExec $A[0] $secret $rest
    $secret = $null
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'Keycloak' }
    if ($out -ne '') { Write-Output ($out -split "`n") }
}
function Invoke-TkKcFile([string[]]$A) {
    $file = $A[1]; $rest = @($A | Select-Object -Skip 2)
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "File not found: $file" }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:'
        Write-TkErr ('  kcadm.sh ' + ($rest -join ' ') + "   (with $file as input)")
        return
    }
    $text = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $file).ProviderPath)
    $out = Invoke-TkKcExec $A[0] $text $rest
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'Keycloak' }
    if ($out -ne '') { Write-Output ($out -split "`n") }
}

# --- PostgreSQL --------------------------------------------------------------------------
function Invoke-TkPgExec([string]$Ns, [string]$Db, [string]$Sql, [string[]]$Vars) {
    $cmd = @('psql', '-X', '-q', "--username=$(Get-TkCfg 'POSTGRES_ADMIN_USER' 'postgres')", "--dbname=$Db", '-v', 'ON_ERROR_STOP=1')
    foreach ($v in @($Vars)) { if ($v) { $cmd += @('-v', $v) } }
    $cmd += @('-f', '-')
    $out = ''
    if ($env:TK_TEST_PSQL) {
        $r = Invoke-TkNativeIn $env:TK_TEST_PSQL @($cmd | Select-Object -Skip 1) $Sql
        $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr; $global:TkS.Class = $global:TkE.Health
        $out = $r.StdOut
    } else {
        $out = Invoke-TkPexec $Ns (Get-TkCfg 'POSTGRES_WORKLOAD' 'statefulset/postgresql') 'postgresql' $Sql $cmd
    }
    if ($global:TkS.Rc -ne 0 -and $global:TkS.Class -eq $global:TkE.Health) {
        $e = [string]$global:TkS.Err
        if ($e -cmatch 'does not exist') { $global:TkS.Class = $global:TkE.NotFound }
        elseif ($e -cmatch 'already exists') { $global:TkS.Class = $global:TkE.Conflict }
        elseif ($e -cmatch 'permission denied|must be owner|must be superuser') { $global:TkS.Class = $global:TkE.Perm }
        elseif ($e -cmatch 'password authentication failed|authentication failed') { $global:TkS.Class = $global:TkE.Auth }
        elseif ($e -cmatch 'could not connect|Connection refused|No such file or directory|the database system is starting up') { $global:TkS.Class = $global:TkE.Health }
        else { $global:TkS.Class = $global:TkE.General }
    }
    return $out
}
function Get-TkPgSql([string]$Sql) {
    return (@('\pset tuples_only on', '\pset format unaligned', "\pset fieldsep '\t'",
              ("SET statement_timeout = '{0}s';" -f (Get-TkCfg 'REQUEST_TIMEOUT' '30')), $Sql) -join "`n")
}
function Invoke-TkPg([string[]]$A) {
    return (Invoke-TkPgExec $A[0] $A[1] (Get-TkPgSql $A[2]) @($A | Select-Object -Skip 3))
}
function Invoke-TkPgRun([string[]]$A) {
    $vars = @($A | Select-Object -Skip 3)
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (psql has no dry run; nothing was changed). Would run in database '$($A[1])':"
        Write-TkErr ('  ' + $A[2])
        if ($vars.Count -gt 0) { Write-TkErr ('  with: ' + ($vars -join ' ')) }
        return
    }
    $out = Invoke-TkPgExec $A[0] $A[1] (Get-TkPgSql $A[2]) $vars
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'PostgreSQL' }
    if ($out -ne '') { Write-Output ($out -split "`n") }
}
function Invoke-TkPgPassword([string[]]$A) {
    $role = $A[1]
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (psql has no dry run; nothing was changed). Would run:'
        Write-TkErr ('  ALTER ROLE "' + $role + '" PASSWORD ' + "'***'")
        return
    }
    $pw = Get-TkSecretText $A[2] $A[3] $A[4] "New password for database role $role"
    if ($pw -match "[`r`n]") { Stop-Tk $global:TkE.Args 'The password must be a single line.' }
    # Inside a SQL string only the single quote needs doubling (standard_conforming_strings).
    $sql = 'ALTER ROLE :"role" PASSWORD ' + "'" + $pw.Replace("'", "''") + "';"
    $pw = $null
    [void](Invoke-TkPgExec $A[0] 'postgres' $sql @("role=$role"))
    $sql = $null
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'PostgreSQL' }
}

# --- Prometheus ------------------------------------------------------------------------------
function Get-TkPromRaw([string]$Path) {
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    $url = [string]$global:TkOpt['prometheus-url']
    if (-not $url) { $url = Get-TkCfg 'PROMETHEUS_URL' '' }
    if ($url) {
        Write-TkDebug "run: GET $($url.TrimEnd('/'))$Path"
        try {
            $resp = Invoke-WebRequest -Uri ($url.TrimEnd('/') + $Path) -UseBasicParsing -TimeoutSec ([int](Get-TkCfg 'REQUEST_TIMEOUT' '30'))
            return [string]$resp.Content
        } catch {
            # Prometheus explains a refused query in a JSON body; pass it on.
            $body = ''
            try { if ($_.ErrorDetails -and $_.ErrorDetails.Message) { $body = [string]$_.ErrorDetails.Message } } catch { $body = '' }
            if (-not $body) {
                try {
                    $rs = $_.Exception.Response.GetResponseStream()
                    if ($rs) { $rd = New-Object System.IO.StreamReader($rs); $body = $rd.ReadToEnd(); $rd.Dispose() }
                } catch { $body = '' }
            }
            if ($body -cmatch '"status"\s*:\s*"error"') { return $body }
            $code = ''
            try { $code = [string][int]$_.Exception.Response.StatusCode } catch { $code = '' }
            $global:TkS.Rc = 1; $global:TkS.Class = $global:TkE.Network
            $global:TkS.Err = if ($code) { "Prometheus at $url answered HTTP $code." } else { $_.Exception.Message }
            return ''
        }
    }
    $ns = Get-TkCfg 'MONITORING_NAMESPACE' 'monitoring'; $svc = Get-TkCfg 'PROMETHEUS_SERVICE' 'prometheus-operated:9090'
    return ((Invoke-TkKube $false 0 $false @('get', "--raw=/api/v1/namespaces/$ns/services/$svc/proxy$Path")) -join "`n")
}
# Get-TkPromJson PATH : the parsed answer, or $null with Rc/Err set.
function Get-TkPromJson([string]$Path) {
    $raw = Get-TkPromRaw $Path
    if ($global:TkS.Rc -ne 0) { return $null }
    $j = $null
    try { $j = $raw | ConvertFrom-Json } catch { $j = $null }
    if ($null -eq $j -or [string]$j.status -ne 'success') {
        $msg = 'unreadable answer'
        if ($null -ne $j -and $j.PSObject.Properties['error']) { $msg = [string]$j.error }
        $global:TkS.Err = "Prometheus answered with an error: $msg"
        $global:TkS.Class = $global:TkE.General; $global:TkS.Rc = 1
        return $null
    }
    return $j
}
function Get-TkProp($Obj, [string]$Name, [string]$Default = '-') {
    if ($null -ne $Obj -and $Obj.PSObject.Properties[$Name] -and [string]$Obj.$Name -ne '') { return [string]$Obj.$Name }
    return $Default
}
function Invoke-TkProm([string[]]$A) {
    $j = Get-TkPromJson ('/api/v1/query?query=' + [uri]::EscapeDataString($A[0]))
    if ($null -eq $j) { return '' }
    $lines = New-Object System.Collections.ArrayList
    foreach ($r in @($j.data.result)) {
        $pairs = @()
        foreach ($p in $r.metric.PSObject.Properties) { $pairs += ($p.Name + '=' + [string]$p.Value) }
        $lab = $pairs -join ','
        if ($lab -eq '') { $lab = '(no labels)' }
        [void]$lines.Add($lab + "`t" + [string]$r.value[1])
    }
    return ($lines -join "`n")
}
function Invoke-TkPromValue([string[]]$A) {
    $j = Get-TkPromJson ('/api/v1/query?query=' + [uri]::EscapeDataString($A[0]))
    if ($null -eq $j) { return '' }
    $res = @($j.data.result)
    if ($res.Count -eq 0) { return '' }
    return [string]$res[0].value[1]
}
function Invoke-TkPromTargets([string[]]$A) {
    $j = Get-TkPromJson '/api/v1/targets?state=active'
    if ($null -eq $j) { return '' }
    $lines = New-Object System.Collections.ArrayList
    $want = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    if ($want -notin @('', 'up', 'down', 'unknown')) { $global:TkS.Err = "Library error: unknown target health $want"; $global:TkS.Rc = 1; return '' }
    foreach ($t in @($j.data.activeTargets)) {
        if ($want -ne '' -and [string]$t.health -cne $want) { continue }
        $who = Get-TkProp $t.labels 'pod' (Get-TkProp $t.labels 'instance' '-')
        [void]$lines.Add((@([string]$t.scrapePool, (Get-TkProp $t.labels 'namespace' '-'), $who, [string]$t.health, (Get-TkProp $t 'lastError' '-')) -join "`t"))
    }
    return ($lines -join "`n")
}
# Invoke-TkPromRange QUERY SINCE STEP : see tk_prom_range.
function Invoke-TkPromRange([string[]]$A) {
    $since = ConvertTo-TkSeconds $(if ($A.Count -gt 1 -and $A[1]) { $A[1] } else { '1h' })
    $step = ConvertTo-TkSeconds $(if ($A.Count -gt 2 -and $A[2]) { $A[2] } else { '60' })
    if ([string]$since -cnotmatch '^[0-9]+$') { $global:TkS.Err = "Not a duration: $($A[1])"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    if ([string]$step -cnotmatch '^[0-9]+$') { $global:TkS.Err = "Not a duration: $($A[2])"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    $since = [long]$since; $step = [long]$step
    if ($step -lt 1) { $step = 1 }
    if ([math]::Floor($since / $step) -gt 11000) { $global:TkS.Err = "Too many samples: ${since}s / ${step}s. Prometheus allows 11000 per series; use a larger --step."; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    $end = [long](Get-TkNowEpoch); $start = $end - $since
    $j = Get-TkPromJson ('/api/v1/query_range?query=' + [uri]::EscapeDataString($A[0]) + "&start=$start&end=$end&step=$step")
    if ($null -eq $j) { return '' }
    $lines = New-Object System.Collections.ArrayList
    foreach ($r in @($j.data.result)) {
        $pairs = @()
        foreach ($p in $r.metric.PSObject.Properties) { $pairs += ($p.Name + '=' + [string]$p.Value) }
        $lab = $pairs -join ','
        if ($lab -eq '') { $lab = '(no labels)' }
        foreach ($v in @($r.values)) {
            $ts = [DateTimeOffset]::FromUnixTimeSeconds([long][math]::Floor([double]$v[0])).UtcDateTime.ToString('yyyy-MM-ddTHH:mm:ssZ')
            [void]$lines.Add($lab + "`t" + $ts + "`t" + [string]$v[1])
        }
    }
    return ($lines -join "`n")
}
function Invoke-TkPromRules([string[]]$A) {
    $j = Get-TkPromJson '/api/v1/rules'
    if ($null -eq $j) { return '' }
    $lines = New-Object System.Collections.ArrayList
    foreach ($g in @($j.data.groups)) {
        foreach ($r in @($g.rules)) {
            [void]$lines.Add((@([string]$g.name, [string]$r.name, [string]$r.type, (Get-TkProp $r 'state' '-'), (Get-TkProp $r 'health' '-')) -join "`t"))
        }
    }
    return ($lines -join "`n")
}
function Invoke-TkPromAlerts([string[]]$A) {
    $j = Get-TkPromJson '/api/v1/alerts'
    if ($null -eq $j) { return '' }
    $lines = New-Object System.Collections.ArrayList
    foreach ($al in @($j.data.alerts)) {
        [void]$lines.Add((@([string]$al.labels.alertname, (Get-TkProp $al.labels 'severity' '-'), [string]$al.state, (Get-TkProp $al.annotations 'summary' '-')) -join "`t"))
    }
    return ($lines -join "`n")
}
function Invoke-TkPromLabelValues([string[]]$A) {
    $j = Get-TkPromJson ('/api/v1/label/' + [uri]::EscapeDataString($A[0]) + '/values')
    if ($null -eq $j) { return '' }
    return (@($j.data) -join "`n")
}
function Invoke-TkPromReady([string[]]$A) {
    return (Get-TkPromRaw '/-/ready')
}

# --- Istio routing checks -----------------------------------------------------------------
$global:TkTplVsHosts = '{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{$hosts := .spec.hosts}}{{if .spec.gateways}}{{range .spec.gateways}}{{$g := .}}{{range $hosts}}{{$g}}{{"\t"}}{{$ns}}{{"\t"}}{{.}}{{"\t"}}{{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}{{else}}{{range $hosts}}mesh{{"\t"}}{{$ns}}{{"\t"}}{{.}}{{"\t"}}{{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}{{end}}'
$global:TkTplGwHosts = '{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{range .spec.servers}}{{range .hosts}}{{$ns}}/{{$n}}{{"\t"}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}'
$global:TkTplVsDests = '{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{range .spec.http}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{range .spec.tcp}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{range .spec.tls}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{end}}'

# Get-TkTplRows TEMPLATE KUBECTL-GET-ARGS : rows of a go-template (array of lines); $null on failure.
function Get-TkTplRows([string]$Template, [string[]]$GetArgs) {
    $tf = New-TkTmpFile 'tpl'
    Set-TkFileText $tf $Template
    $out = Invoke-TkKube $false 0 $false (@('get') + $GetArgs + @('-o', "go-template-file=$tf"))
    if ($global:TkS.Rc -ne 0) { return $null }
    return ,@(@($out) -join "`n" -split "`n" | Where-Object { $_ -ne '' })
}
function Get-TkVsScope {
    if ($global:TkOpt['all-namespaces'] -or -not $global:TkOpt['namespace']) { return '--all-namespaces' }
    return "--namespace=$($global:TkOpt['namespace'])"
}
function Get-TkSortedText([System.Collections.ArrayList]$Lines) {
    $arr = [string[]]$Lines.ToArray([string])
    [Array]::Sort($arr, [StringComparer]::Ordinal)
    return ($arr -join "`n")
}
function Invoke-TkRouteConflicts([string[]]$A) {
    $rows = Get-TkTplRows $global:TkTplVsHosts @('virtualservices.networking.istio.io', '--all-namespaces')
    if ($null -eq $rows) { return '' }
    $count = @{}; $who = @{}; $seen = @{}; $order = New-Object System.Collections.ArrayList
    foreach ($r in $rows) {
        $f = $r -split "`t"
        $g = $f[0]; if ($g -ne 'mesh' -and $g -notmatch '/') { $g = $f[1] + '/' + $g }
        $k = $g + "`t" + $f[2]
        if ($seen.ContainsKey($k + "`t" + $f[3])) { continue }
        $seen[$k + "`t" + $f[3]] = $true
        if (-not $count.ContainsKey($k)) { $count[$k] = 0; $who[$k] = ''; [void]$order.Add($k) }
        $count[$k]++
        if ($who[$k] -eq '') { $who[$k] = $f[3] } else { $who[$k] = $who[$k] + ', ' + $f[3] }
    }
    $lines = New-Object System.Collections.ArrayList
    foreach ($k in $order) {
        if ($count[$k] -gt 1) {
            $p = $k -split "`t"
            $where = if ($p[0] -eq 'mesh') { 'the mesh (no gateway)' } else { 'gateway ' + $p[0] }
            [void]$lines.Add(('host {0} on {1} is claimed by {2} VirtualServices: {3}' -f $p[1], $where, $count[$k], $who[$k]))
        }
    }
    return (Get-TkSortedText $lines)
}
function Invoke-TkRouteGatewayProblems([string[]]$A) {
    $vs = Get-TkTplRows $global:TkTplVsHosts @('virtualservices.networking.istio.io', (Get-TkVsScope))
    if ($null -eq $vs) { return '' }
    $gwRows = Get-TkTplRows $global:TkTplGwHosts @('gateways.networking.istio.io', '--all-namespaces')
    if ($null -eq $gwRows) { return '' }
    $hosts = @{}
    foreach ($r in $gwRows) {
        $f = $r -split "`t"
        $h = $f[1] -replace '^[^/]*/', ''
        if ($hosts.ContainsKey($f[0])) { $hosts[$f[0]] = $hosts[$f[0]] + ',' + $h } else { $hosts[$f[0]] = $h }
    }
    $lines = New-Object System.Collections.ArrayList; $miss = @{}
    foreach ($r in $vs) {
        $f = $r -split "`t"
        if ($f[0] -eq 'mesh') { continue }
        $g = $f[0]; if ($g -notmatch '/') { $g = $f[1] + '/' + $g }
        if (-not $hosts.ContainsKey($g)) {
            $mk = $f[3] + "`t" + $g
            if (-not $miss.ContainsKey($mk)) { $miss[$mk] = $true; [void]$lines.Add("VirtualService $($f[3]): gateway $g does not exist") }
            continue
        }
        $ok = $false
        foreach ($gh in ($hosts[$g] -split ',')) {
            if ($gh -eq '*' -or $gh -ceq $f[2]) { $ok = $true }
            elseif ($gh.StartsWith('*.') -and $f[2].Length -gt ($gh.Length - 1) -and $f[2].EndsWith($gh.Substring(1), [StringComparison]::Ordinal)) { $ok = $true }
        }
        if (-not $ok) { [void]$lines.Add("VirtualService $($f[3]): host $($f[2]) is not served by gateway $g (it serves: $($hosts[$g]))") }
    }
    return (Get-TkSortedText $lines)
}
function Invoke-TkRouteBackendProblems([string[]]$A) {
    $domain = Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local'
    $rows = Get-TkTplRows $global:TkTplVsDests @('virtualservices.networking.istio.io', (Get-TkVsScope))
    if ($null -eq $rows) { return '' }
    $uniq = [string[]]@($rows | Select-Object -Unique)
    [Array]::Sort($uniq, [StringComparer]::Ordinal)
    $lines = New-Object System.Collections.ArrayList
    foreach ($r in $uniq) {
        $f = $r -split "`t"
        $ns = $f[0]; $name = $f[1]; $h = $f[2]
        if (-not $h) { continue }
        $parts = $h -split '\.'
        if ($h.EndsWith(".svc.$domain") -or $h.EndsWith('.svc')) { $sname = $parts[0]; $sns = $parts[1] }
        elseif ($parts.Count -ge 3) {
            [void]$lines.Add("VirtualService $ns/${name}: destination $h is outside the cluster (not checked; needs a ServiceEntry when outbound traffic is restricted)")
            continue
        }
        elseif ($parts.Count -eq 2) { $sname = $parts[0]; $sns = $parts[1] }
        else { $sname = $h; $sns = $ns }
        [void](Invoke-TkKube $false 0 $false @('get', 'service', $sname, "--namespace=$sns", '-o', 'name'))
        if ($global:TkS.Rc -ne 0) {
            if ($global:TkS.Class -eq $global:TkE.NotFound) {
                [void]$lines.Add("VirtualService $ns/${name}: Service $sname does not exist in namespace $sns")
                $global:TkS.Rc = 0
                continue
            }
            return ''
        }
        $ready = Get-TkTplRows '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' @('endpointslices.discovery.k8s.io', "--namespace=$sns", "--selector=kubernetes.io/service-name=$sname")
        if ($null -eq $ready) { return '' }
        if (@($ready).Count -eq 0) { [void]$lines.Add("VirtualService $ns/${name}: Service $sname in namespace $sns has no ready endpoint") }
    }
    $global:TkS.Rc = 0
    return ($lines -join "`n")
}
function Invoke-TkGatewayAddress([string[]]$A) {
    $rows = Get-TkTplRows '{{range .items}}{{range .status.loadBalancer.ingress}}{{or .ip .hostname}}{{"\n"}}{{end}}{{end}}' @('services', "--namespace=$(Get-TkCfg 'ISTIO_GATEWAY_NAMESPACE' 'istio-ingress')", "--selector=$(Get-TkCfg 'ISTIO_GATEWAY_SELECTOR' 'istio=ingressgateway')")
    if ($null -eq $rows) { return '' }
    if (@($rows).Count -eq 0) { $global:TkS.Rc = 1; $global:TkS.Class = $global:TkE.NotFound; return '' }
    return [string]@($rows)[0]
}

# --- Requests and certificates inside the mesh ---------------------------------------------
# Invoke-TkPodHttp NS POD METHOD URL [TOKEN-FILE] [SECONDS] : see tk_pod_http.
function Invoke-TkPodHttp([string[]]$A) {
    $ns = $A[0]; $pod = $A[1]
    $method = if ($A.Count -gt 2 -and $A[2]) { $A[2] } else { 'GET' }
    $url = $A[3]
    $tokenf = if ($A.Count -gt 4) { $A[4] } else { '' }
    $secs = if ($A.Count -gt 5 -and $A[5]) { $A[5] } else { '10' }
    $cmd = @('curl', '--silent', '--show-error', '--output', '/dev/null', '--max-time', $secs, '--request', $method)
    $in = ''
    if ($tokenf) {
        if (-not (Test-Path -LiteralPath $tokenf -PathType Leaf)) {
            $global:TkS.Err = "Token file not found: $tokenf"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2
            return ''
        }
        $in = 'Authorization: Bearer ' + ([IO.File]::ReadAllText((Resolve-Path -LiteralPath $tokenf).ProviderPath) -replace "[`r`n]", '')
        $cmd += @('--header', '@-')
    }
    $cmd += @('--write-out', '%{http_code}', $url)
    $out = (Invoke-TkPexec $ns "pod/$pod" '' $in $cmd) -replace "[`r`n]", ''
    $in = $null
    if ($global:TkS.Rc -ne 0 -and $global:TkS.Class -eq $global:TkE.Health) { $global:TkS.Rc = 0; return '000' }
    if ($global:TkS.Rc -ne 0) { return '' }
    if ($out -eq '') { return '000' }
    return $out
}
function Invoke-TkProxyCerts([string[]]$A) {
    $raw = Invoke-TkPexec $A[0] "pod/$($A[1])" 'istio-proxy' '' @('pilot-agent', 'request', 'GET', 'certs')
    if ($global:TkS.Rc -ne 0) { return '' }
    $j = $null
    try { $j = ConvertFrom-TkJson $raw } catch { $j = $null }
    if ($null -eq $j) { $global:TkS.Rc = 1; $global:TkS.Err = 'The proxy did not return a readable certificate list.'; return '' }
    $lines = New-Object System.Collections.ArrayList
    foreach ($c in @($j.certificates)) {
        if ($null -eq $c) { continue }
        foreach ($pair in @(@('workload', 'cert_chain'), @('root', 'ca_cert'))) {
            if (-not $c.PSObject.Properties[$pair[1]]) { continue }
            foreach ($e in @($c.($pair[1]))) {
                if ($null -eq $e) { continue }
                $names = @()
                if ($e.PSObject.Properties['subject_alt_names']) {
                    foreach ($n in @($e.subject_alt_names)) {
                        if ($null -eq $n) { continue }
                        if ($n.PSObject.Properties['uri']) { $names += [string]$n.uri } elseif ($n.PSObject.Properties['dns']) { $names += [string]$n.dns } else { $names += '' }
                    }
                }
                $days = if ($e.PSObject.Properties['days_until_expiration']) { [string]$e.days_until_expiration } else { '' }
                $from = if ($e.PSObject.Properties['valid_from']) { Get-TkJsonText $e.valid_from } else { '' }
                $to = if ($e.PSObject.Properties['expiration_time']) { Get-TkJsonText $e.expiration_time } else { '' }
                [void]$lines.Add((@($pair[0], ($names -join ','), $from, $to, $days) -join "`t"))
            }
        }
    }
    return ($lines -join "`n")
}
function Invoke-TkMtlsEffective([string[]]$A) {
    $ns = $A[0]; $root = Get-TkCfg 'ISTIO_NAMESPACE' 'istio-system'
    $t = '{{range .items}}{{if not .spec.selector}}{{with .spec.mtls}}{{.mode}}{{end}}{{"\t"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}'
    foreach ($scope in @(@($ns, 'PeerAuthentication'), @($root, 'mesh-wide PeerAuthentication'))) {
        $rows = Get-TkTplRows $t @('peerauthentications.security.istio.io', "--namespace=$($scope[0])")
        if ($null -eq $rows) { return '' }
        foreach ($r in @($rows)) {
            $f = $r -split "`t"
            if ($f[0] -ne '' -and $f[0] -ne 'UNSET') { return ('{0} ({1} {2}/{3})' -f $f[0], $scope[1], $scope[0], $f[1]) }
        }
    }
    return 'PERMISSIVE (Istio default: no PeerAuthentication applies)'
}

# --- Certificates with OpenSSL -----------------------------------------------------------------
function Assert-TkOpenssl {
    if (-not (Test-TkHas 'openssl')) { Stop-Tk $global:TkE.Dep 'Required tool not found on PATH: openssl  (install: https://www.openssl.org/ or your package manager)' }
}
# New-TkPrivateFile PATH : an empty file that only the current user can read.
function New-TkPrivateFile([string]$Path) {
    [IO.File]::WriteAllBytes($Path, (New-Object byte[] 0))
    if ($IsLinux -or $IsMacOS) { & chmod 600 $Path 2>$null }
    else {
        try { & icacls $Path /inheritance:r /grant:r "$($env:USERNAME):(R,W)" 2>$null | Out-Null } catch { Write-TkDebug "could not restrict access to $Path" }
    }
}
function Invoke-TkOpensslRun([string[]]$ArgList) {
    $r = Invoke-TkNative 'openssl' $ArgList
    if ($r.ExitCode -ne 0) {
        if ($r.StdErr) { Write-TkErr $r.StdErr }
        Stop-Tk $global:TkE.Tls "openssl $($ArgList[0]) failed (exit $($r.ExitCode))."
    }
}
function Set-TkLines([string]$Path, [string[]]$Lines) { Set-TkFileText $Path (($Lines -join "`n") + "`n") }
function Invoke-TkCertCa([string[]]$A) {
    $dir = $A[0]; $cn = $A[1]; $days = $A[2]
    Assert-TkOpenssl
    $key = [IO.Path]::Combine($dir, 'ca.key'); $crt = [IO.Path]::Combine($dir, 'ca.crt')
    if ((Test-Path -LiteralPath $key) -and -not $global:TkOpt['force']) {
        Stop-Tk $global:TkE.Conflict "A certificate authority already exists in $dir (ca.key). A new one would make every certificate signed by the old one untrusted. Use --force to replace it."
    }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (nothing was written): would create $dir/ca.key (private key, owner-only) and $dir/ca.crt (CN=$cn, valid $days days)."
        return
    }
    [void](New-Item -ItemType Directory -Force -Path $dir)
    $cfg = New-TkTmpFile 'cacfg'
    Set-TkLines $cfg @('[req]', 'distinguished_name = dn', 'prompt = no', 'x509_extensions = v3_ca', '[dn]', "CN = $cn", 'O = Kubernetes Platform Toolkit Demonstration',
        '[v3_ca]', 'basicConstraints = critical, CA:TRUE, pathlen:0', 'keyUsage = critical, keyCertSign, cRLSign', 'subjectKeyIdentifier = hash')
    New-TkPrivateFile $key
    Invoke-TkOpensslRun @('genpkey', '-algorithm', 'RSA', '-pkeyopt', 'rsa_keygen_bits:3072', '-out', $key)
    Invoke-TkOpensslRun @('req', '-x509', '-new', '-key', $key, '-sha256', '-days', $days, '-config', $cfg, '-out', $crt)
    Write-TkErr "Created $dir/ca.crt (public, give it to clients as their trust anchor) and $dir/ca.key (PRIVATE, never share or commit it)."
}
function Invoke-TkCertLeaf([string[]]$A) {
    $kind = $A[0]; $dir = $A[1]; $name = $A[2]; $cn = $A[3]; $days = $A[4]; $cadir = $A[5]
    $sans = (@($A | Select-Object -Skip 6 | Where-Object { $_ }) -join ',')
    Assert-TkOpenssl
    $caCrt = [IO.Path]::Combine($cadir, 'ca.crt'); $caKey = [IO.Path]::Combine($cadir, 'ca.key')
    if (-not ((Test-Path -LiteralPath $caCrt -PathType Leaf) -and (Test-Path -LiteralPath $caKey -PathType Leaf))) {
        Stop-Tk $global:TkE.NotFound "No certificate authority in $cadir (ca.crt and ca.key). Create one with create-demo-ca."
    }
    $key = [IO.Path]::Combine($dir, "$name.key"); $crt = [IO.Path]::Combine($dir, "$name.crt"); $chain = [IO.Path]::Combine($dir, "$name-fullchain.crt")
    if ((Test-Path -LiteralPath $key) -and -not $global:TkOpt['force']) {
        Stop-Tk $global:TkE.Conflict "$dir/$name.key already exists. Use --force to replace the key and certificate."
    }
    $eku = switch ($kind) { 'server' { 'serverAuth' } 'client' { 'clientAuth' } default { Stop-Tk $global:TkE.General "Library error: unknown certificate kind $kind" } }
    if ($global:TkOpt['dry-run']) {
        $shown = if ($sans) { $sans } else { 'none' }
        Write-TkErr "PREVIEW ONLY (nothing was written): would create $dir/$name.key, $dir/$name.crt and $dir/$name-fullchain.crt (CN=$cn, $eku, names: $shown, signed by $cadir/ca.crt)."
        return
    }
    [void](New-Item -ItemType Directory -Force -Path $dir)
    $cfg = New-TkTmpFile 'leafcfg'
    Set-TkLines $cfg @('[req]', 'distinguished_name = dn', 'prompt = no', '[dn]', "CN = $cn")
    $ext = New-TkTmpFile 'leafext'
    $extLines = @('[v3_leaf]', 'basicConstraints = critical, CA:FALSE', 'keyUsage = critical, digitalSignature, keyEncipherment', "extendedKeyUsage = $eku", 'subjectKeyIdentifier = hash', 'authorityKeyIdentifier = keyid')
    if ($sans) { $extLines += "subjectAltName = $sans" }
    Set-TkLines $ext $extLines
    $csr = "$cfg.csr"
    New-TkPrivateFile $key
    Invoke-TkOpensslRun @('genpkey', '-algorithm', 'RSA', '-pkeyopt', 'rsa_keygen_bits:2048', '-out', $key)
    Invoke-TkOpensslRun @('req', '-new', '-key', $key, '-sha256', '-config', $cfg, '-out', $csr)
    if ($global:TkOpt['expired']) {
        $work = "$cfg.ca"
        [void](New-Item -ItemType Directory -Force -Path ([IO.Path]::Combine($work, 'new')))
        [IO.File]::WriteAllBytes([IO.Path]::Combine($work, 'index.txt'), (New-Object byte[] 0))
        # OpenSSL reads its configuration with forward slashes on every platform.
        $w = $work.Replace('\', '/')
        Set-TkLines ([IO.Path]::Combine($work, 'ca.cnf')) @('[ca]', 'default_ca = tk', '[tk]', "database = $w/index.txt", "new_certs_dir = $w/new", "serial = $w/serial", 'default_md = sha256', 'policy = any', 'unique_subject = no', '[any]', 'commonName = supplied')
        Invoke-TkOpensslRun @('ca', '-batch', '-config', ([IO.Path]::Combine($work, 'ca.cnf')), '-notext', '-create_serial', '-in', $csr, '-out', $crt,
            '-cert', $caCrt, '-keyfile', $caKey, '-startdate', '200101000000Z', '-enddate', '200102000000Z', '-extfile', $ext, '-extensions', 'v3_leaf')
        Invoke-TkWarn @("The certificate $dir/$name.crt is EXPIRED on purpose (valid 2020-01-01 to 2020-01-02). Use it only for rejection tests.")
    } else {
        Invoke-TkOpensslRun @('x509', '-req', '-in', $csr, '-CA', $caCrt, '-CAkey', $caKey, '-CAcreateserial', '-CAserial', "$cfg.srl", '-sha256', '-days', $days, '-extfile', $ext, '-extensions', 'v3_leaf', '-out', $crt)
    }
    Set-TkFileText $chain ([IO.File]::ReadAllText($crt) + [IO.File]::ReadAllText($caCrt))
    Write-TkErr "Created $dir/$name.crt, $dir/$name-fullchain.crt (public) and $dir/$name.key (PRIVATE, never share or commit it)."
}
# Get-TkCertEnd FILE : expiry of a certificate as a UTC DateTime, or $null.
function Get-TkCertEnd([string]$File) {
    $r = Invoke-TkNative 'openssl' @('x509', '-in', $File, '-noout', '-enddate')
    if ($r.ExitCode -ne 0 -or $r.StdOut -notmatch '=') { return $null }
    $text = (($r.StdOut -split '=', 2)[1].Trim() -replace '\s+', ' ')
    try {
        return [DateTime]::ParseExact($text, 'MMM d HH:mm:ss yyyy GMT', [Globalization.CultureInfo]::InvariantCulture,
            ([Globalization.DateTimeStyles]::AssumeUniversal -bor [Globalization.DateTimeStyles]::AdjustToUniversal))
    } catch { return $null }
}
function Get-TkCertDays([string]$File) {
    $end = Get-TkCertEnd $File
    if ($null -eq $end) { return $null }
    $secs = [long][math]::Floor(($end - [DateTime]::UtcNow).TotalSeconds)
    if ($secs -ge 0) { return [string][long][math]::Floor($secs / 86400) }
    return '-' + [string]([long][math]::Floor((-$secs) / 86400) + 1)
}
function Test-TkCertFile([string]$File) {
    if (-not (Test-TkHas 'openssl')) { $global:TkS.Err = 'openssl: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return $false }
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { $global:TkS.Err = "File not found: $File"; $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Rc = 6; return $false }
    return $true
}
function Invoke-TkCertDaysLeft([string[]]$A) {
    if (-not (Test-TkCertFile $A[0])) { return '' }
    $d = Get-TkCertDays $A[0]
    if ($null -eq $d) { $global:TkS.Err = "Cannot read a certificate from $($A[0])"; $global:TkS.Class = $global:TkE.Tls; $global:TkS.Rc = 12; return '' }
    return $d
}
function Get-TkCertTextLine([string[]]$Lines, [string]$Marker) {
    for ($i = 0; $i -lt $Lines.Count - 1; $i++) { if ($Lines[$i] -match [regex]::Escape($Marker)) { return $Lines[$i + 1].Trim() } }
    return $null
}
function Invoke-TkCertInfo([string[]]$A) {
    $f = $A[0]
    if (-not (Test-TkCertFile $f)) { return '' }
    $t = Invoke-TkNative 'openssl' @('x509', '-in', $f, '-noout', '-text')
    if ($t.ExitCode -ne 0) { $global:TkS.Err = "Cannot read a certificate from $f (PEM expected)"; $global:TkS.Class = $global:TkE.Tls; $global:TkS.Rc = 12; return '' }
    $lines = @($t.StdOut -split "`n")
    $one = {
        param([string[]]$x, [string]$strip)
        $r = Invoke-TkNative 'openssl' (@('x509', '-in', $f, '-noout') + $x)
        return ($r.StdOut.Trim() -replace $strip, '')
    }
    $san = Get-TkCertTextLine $lines 'X509v3 Subject Alternative Name'; if ($null -eq $san) { $san = '' }
    $eku = Get-TkCertTextLine $lines 'X509v3 Extended Key Usage'; if ($null -eq $eku) { $eku = '-' }
    $isCa = if ($t.StdOut -match 'CA:TRUE') { 'yes' } else { 'no' }
    $out = @(
        ("Subject`t" + (& $one @('-subject', '-nameopt', 'RFC2253') '^subject= *')),
        ("Issuer`t" + (& $one @('-issuer', '-nameopt', 'RFC2253') '^issuer= *')),
        ("Serial number`t" + (& $one @('-serial') '^serial=')),
        ("Valid from`t" + (& $one @('-startdate') '^notBefore=')),
        ("Valid until`t" + (& $one @('-enddate') '^notAfter=')),
        ("Days left`t" + (Get-TkCertDays $f)),
        ("Names (SAN)`t" + $san),
        ("Certificate authority`t" + $isCa),
        ("Usage`t" + $eku)
    )
    return ($out -join "`n")
}
function Invoke-TkCertVerify([string[]]$A) {
    if (-not (Test-TkHas 'openssl')) { $global:TkS.Err = 'openssl: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    # Further certificates in the file (intermediates) may complete the chain.
    # Without a CA file this computer's default trust store decides.
    $va = if ($A[0]) { @('verify', '-CAfile', $A[0], '-untrusted', $A[1], $A[1]) } else { @('verify', '-untrusted', $A[1], $A[1]) }
    $r = Invoke-TkNative 'openssl' $va
    $global:TkS.Rc = $r.ExitCode
    $all = @(@($r.StdErr -split "`n") + @($r.StdOut -split "`n") | Where-Object { $_ -ne '' -and $_ -notmatch ': OK$' })
    $global:TkS.Err = ($all -join ' ')
    if ($r.ExitCode -eq 0) { return 'OK' }
    $global:TkS.Class = $global:TkE.Tls
    return ''
}
function Invoke-TkCertHasSan([string[]]$A) {
    if (-not (Test-TkHas 'openssl')) { $global:TkS.Err = 'openssl: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $t = Invoke-TkNative 'openssl' @('x509', '-in', $A[0], '-noout', '-text')
    $san = Get-TkCertTextLine @($t.StdOut -split "`n") 'X509v3 Subject Alternative Name'
    $hit = $false
    if ($san) {
        foreach ($item in ($san -split ',')) {
            $i = $item.Trim()
            if ($i -ceq "DNS:$($A[1])" -or $i -ceq "IP Address:$($A[1])" -or $i -ceq "URI:$($A[1])") { $hit = $true }
            # A wildcard name covers exactly one more label: *.demo.local covers
            # shop.demo.local, but neither demo.local nor a.b.demo.local.
            if ($i.StartsWith('DNS:*.')) {
                $suffix = $i.Substring(5)
                $w = [string]$A[1]
                if ($w.EndsWith($suffix, [System.StringComparison]::Ordinal)) {
                    $label = $w.Substring(0, $w.Length - $suffix.Length)
                    if ($label -ne '' -and -not $label.Contains('.')) { $hit = $true }
                }
            }
        }
    }
    if (-not $hit) { $global:TkS.Rc = 1; $global:TkS.Class = $global:TkE.Tls }
    if ($san) { return $san }
    return '(none)'
}
# Use-TkPasswordFile PWFILE PROMPT ACTION : run ACTION with the path of a file
# that holds the password (the given file, or a private temporary copy of what
# was typed at a hidden prompt).
function Get-TkPasswordFile([string]$PwFile, [string]$Prompt) {
    if ($PwFile) {
        $v = Get-TkSecretFromFile $PwFile
    } else {
        $v = Get-TkSecretValue '' $Prompt
    }
    $tmp = New-TkTmpFile 'pw'
    New-TkPrivateFile $tmp
    Set-TkFileText $tmp $v
    return $tmp
}
function Invoke-TkP12Keystore([string[]]$A) {
    $out = $A[0]; $cert = $A[1]; $key = $A[2]; $ca = $A[3]; $alias = $A[4]; $pw = $A[5]
    Assert-TkOpenssl
    if ((Test-Path -LiteralPath $out) -and -not $global:TkOpt['force']) { Stop-Tk $global:TkE.Conflict "$out already exists. Use --force to replace it." }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (nothing was written): would create the PKCS12 keystore $out (alias $alias) from $cert and its key."
        return
    }
    $pf = Get-TkPasswordFile $pw 'Password for the new keystore'
    New-TkPrivateFile $out
    try { Invoke-TkOpensslRun @('pkcs12', '-export', '-in', $cert, '-inkey', $key, '-certfile', $ca, '-name', $alias, '-out', $out, '-passout', "file:$pf") }
    finally { [IO.File]::WriteAllBytes($pf, (New-Object byte[] 0)) }
    Write-TkErr "Created $out (contains a PRIVATE key; protect it like the key file)."
}
function Invoke-TkP12Truststore([string[]]$A) {
    $out = $A[0]; $ca = $A[1]; $alias = $A[2]; $pw = $A[3]
    if (-not (Test-TkHas 'keytool')) { Stop-Tk $global:TkE.Dep 'Required tool not found on PATH: keytool  (it is part of every JDK; install Java 25 and add its bin folder to PATH)' }
    if ((Test-Path -LiteralPath $out) -and -not $global:TkOpt['force']) { Stop-Tk $global:TkE.Conflict "$out already exists. Use --force to replace it." }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (nothing was written): would create the PKCS12 trust store $out with $ca as trusted certificate '$alias'."
        return
    }
    $pf = Get-TkPasswordFile $pw 'Password for the new trust store'
    if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force }
    Write-TkDebug "run: keytool -importcert ... -keystore $out"
    try { $r = Invoke-TkNative 'keytool' @('-importcert', '-noprompt', '-trustcacerts', '-alias', $alias, '-file', $ca, '-keystore', $out, '-storetype', 'PKCS12', '-storepass:file', $pf) }
    finally { [IO.File]::WriteAllBytes($pf, (New-Object byte[] 0)) }
    if ($r.ExitCode -ne 0) {
        if ($r.StdErr) { Write-TkErr $r.StdErr }
        Stop-Tk $global:TkE.Tls "keytool failed (exit $($r.ExitCode))."
    }
    Write-TkErr "Created $out (holds only public certificates; the password protects it against tampering)."
}

# Invoke-TkTlsSecretRows NS : see tk_tls_secret_rows.
function Invoke-TkTlsSecretRows([string[]]$A) {
    $ns = $A[0]
    if (-not (Test-TkHas 'openssl')) { $global:TkS.Err = 'openssl: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $names = Get-TkTplRows '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' @('secrets', "--namespace=$ns")
    if ($null -eq $names) { return '' }
    $lines = New-Object System.Collections.ArrayList
    $cf = New-TkTmpFile 'crt'
    foreach ($n in @($names)) {
        $tf = New-TkTmpFile 'tpl'
        Set-TkFileText $tf '{{with index .data "tls.crt"}}{{. | base64decode}}{{end}}'
        $pem = (Invoke-TkKube $false 0 $false @('get', 'secret', $n, "--namespace=$ns", '-o', "go-template-file=$tf")) -join "`n"
        if ($global:TkS.Rc -ne 0) { return '' }
        Set-TkFileText $cf ($pem + "`n")
        $days = Get-TkCertDays $cf
        if ($null -ne $days) {
            $end = ((Invoke-TkNative 'openssl' @('x509', '-in', $cf, '-noout', '-enddate')).StdOut.Trim() -replace '^notAfter=', '')
            $subj = ((Invoke-TkNative 'openssl' @('x509', '-in', $cf, '-noout', '-subject', '-nameopt', 'RFC2253')).StdOut.Trim() -replace '^subject= *', '')
            $san = Get-TkCertTextLine @((Invoke-TkNative 'openssl' @('x509', '-in', $cf, '-noout', '-text')).StdOut -split "`n") 'X509v3 Subject Alternative Name'
            if (-not $subj) { $subj = '-' }
            if (-not $san) { $san = '-' }
            [void]$lines.Add((@($n, $days, $end, $subj, $san) -join "`t"))
        } else {
            [void]$lines.Add((@($n, '?', '(no readable certificate in tls.crt)', '-', '-') -join "`t"))
        }
    }
    $global:TkS.Rc = 0
    return ($lines -join "`n")
}

# fn wrapper: a random string of letters and digits (see Get-TkRandomString).
function Invoke-TkRandomString([string[]]$A) { return (Get-TkRandomString ([int]$A[0])) }

# Invoke-TkSecretCopy NAME FROM-NAMESPACE TO-NAMESPACE : see tk_secret_copy.
function Invoke-TkSecretCopy([string[]]$A) {
    $name = $A[0]; $from = $A[1]; $to = $A[2]
    $tf = New-TkTmpFile 'tpl'
    Set-TkFileText $tf ('{"apiVersion":"v1","kind":"Secret","metadata":{"name":"{{.metadata.name}}","labels":{"app.kubernetes.io/managed-by":"k8s-platform-toolkit","tk.toolkit/copied-from":"' + $from + '"}},"type":"{{.type}}","data":{ {{- $first := true}}{{range $k, $v := .data}}{{if not $first}},{{end}}"{{$k}}":"{{$v}}"{{$first = false}}{{end}} }}')
    $mf = (New-TkTmpFile 'copy') + '.json'
    New-TkPrivateFile $mf
    $json = (Invoke-TkKube $false 0 $false @('get', 'secret', $name, "--namespace=$from", '-o', "go-template-file=$tf")) -join "`n"
    if ($global:TkS.Rc -ne 0) {
        Remove-Item -LiteralPath $mf -Force -ErrorAction SilentlyContinue
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
    Set-TkFileText $mf $json
    $json = $null
    try {
        if ($global:TkOpt['dry-run']) {
            $o = Invoke-TkKube $false 0 $true @('apply', '-f', $mf, "--namespace=$to", '--field-manager=k8s-platform-toolkit', '--dry-run=server')
            if ($o) { Write-TkErr (@($o) -join "`n") }
            Write-TkErr "DRY RUN: secret/$name would be copied from namespace $from to $to (values hidden)."
            return
        }
        $o = Invoke-TkKube $false 0 $true @('apply', '-f', $mf, "--namespace=$to", '--field-manager=k8s-platform-toolkit')
        if ($o) { Write-Output $o }
    } finally { Remove-Item -LiteralPath $mf -Force -ErrorAction SilentlyContinue }
    Write-TkErr "Done: secret/$name copied from namespace $from to $to (values hidden)."
}

# Invoke-TkPgDump NS DATABASE OUTFILE : see tk_pg_dump.
function Invoke-TkPgDump([string[]]$A) {
    $ns = $A[0]; $db = $A[1]; $out = $A[2]
    if ((Test-Path -LiteralPath $out) -and -not $global:TkOpt['force']) { Stop-Tk $global:TkE.Conflict "The file already exists: $out (use --force to overwrite it)." }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (nothing was read or written): would dump database '$db' with pg_dump (custom format) into $out."
        return
    }
    $dir = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($out))
    if ($dir) { [void](New-Item -ItemType Directory -Force -Path $dir) }
    $text = Invoke-TkPexec $ns (Get-TkCfg 'POSTGRES_WORKLOAD' 'statefulset/postgresql') 'postgresql' '' @('bash', '-c', 'set -o pipefail; pg_dump --username=$1 --dbname=$2 --format=custom --no-password | base64', 'tk', (Get-TkCfg 'POSTGRES_ADMIN_USER' 'postgres'), $db)
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'PostgreSQL' }
    try { $bytes = [Convert]::FromBase64String(($text -replace '\s', '')) } catch { Stop-Tk $global:TkE.General 'Cannot decode the dump received from the pod.' }
    if ($bytes.Length -eq 0) { Stop-Tk $global:TkE.General "The dump is empty. Nothing usable was written to $out." }
    New-TkPrivateFile $out
    [IO.File]::WriteAllBytes([IO.Path]::GetFullPath($out), $bytes)
    Write-TkErr "Done: database '$db' saved to $out ($($bytes.Length) bytes). The file contains ALL data of the database, including password hashes: store it encrypted."
}
# Invoke-TkPgRestore NS DATABASE INFILE : see tk_pg_restore.
function Invoke-TkPgRestore([string[]]$A) {
    $ns = $A[0]; $db = $A[1]; $in = $A[2]
    if (-not (Test-Path -LiteralPath $in -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "Backup file not found: $in" }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "PREVIEW ONLY (nothing was changed): would restore database '$db' from $in with pg_restore --clean --single-transaction."
        return
    }
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $in).ProviderPath), [Base64FormattingOptions]::InsertLineBreaks)
    [void](Invoke-TkPexec $ns (Get-TkCfg 'POSTGRES_WORKLOAD' 'statefulset/postgresql') 'postgresql' $b64 @('bash', '-c', 'set -o pipefail; base64 -d | pg_restore --username=$1 --dbname=$2 --clean --if-exists --single-transaction --exit-on-error --no-password', 'tk', (Get-TkCfg 'POSTGRES_ADMIN_USER' 'postgres'), $db))
    $b64 = $null
    if ($global:TkS.Rc -ne 0) { Stop-TkPlatform 'PostgreSQL' }
    Write-TkErr "Done: database '$db' was restored from $in."
}

# --- RabbitMQ (demonstration queue) ---------------------------------------------------------
# Invoke-TkRabbit NS POD ACTION QUEUE [COUNT] : see tk_rabbit.
function Invoke-TkRabbit([string[]]$A) {
    $ns = $A[0]; $pod = $A[1]; $action = $A[2]; $queue = $A[3]
    $count = if ($A.Count -gt 4 -and $A[4]) { [int]$A[4] } else { 1 }
    $mns = Get-TkCfg 'MESSAGING_NAMESPACE' 'messaging'
    $base = "http://rabbitmq.$mns.svc.$(Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local'):15672/api"
    if ($queue -cnotmatch '^[A-Za-z0-9._-]+$') { $global:TkS.Err = 'Queue names may contain letters, digits, dot, underscore and hyphen only.'; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    $user = Get-TkSecretText '' "$mns/rabbitmq-auth" 'username' ''
    $pass = (Get-TkSecretText '' "$mns/rabbitmq-auth" 'password' '').Replace('\', '\\').Replace('"', '\"')
    $head = "silent`nshow-error`nfail`nmax-time = 20`nuser = `"${user}:${pass}`"`nheader = `"content-type: application/json`"`n"
    $cf = $head
    switch ($action) {
        'declare' { $cf += 'request = "PUT"' + "`n" + 'data = "{\"auto_delete\":false,\"durable\":true,\"arguments\":{}}"' + "`n" + "url = `"$base/queues/%2F/$queue`"`n" }
        'publish' {
            $sb = New-Object System.Text.StringBuilder
            for ($n = 1; $n -le $count; $n++) {
                if ($n -gt 1) { [void]$sb.Append("next`n" + $head) }
                [void]$sb.Append('request = "POST"' + "`n" + 'output = "/dev/null"' + "`n" + 'data = "{\"properties\":{\"delivery_mode\":2},\"routing_key\":\"' + $queue + '\",\"payload\":\"toolkit demonstration message ' + $n + '\",\"payload_encoding\":\"string\"}"' + "`n" + "url = `"$base/exchanges/%2F/amq.default/publish`"`n")
            }
            $cf += $sb.ToString()
        }
        'consume' { $cf += 'request = "POST"' + "`n" + 'data = "{\"count\":' + $count + ',\"ackmode\":\"ack_requeue_false\",\"encoding\":\"auto\"}"' + "`n" + "url = `"$base/queues/%2F/$queue/get`"`n" }
        'depth' { $cf += "url = `"$base/queues/%2F/${queue}?columns=name,messages,messages_ready,consumers`"`n" }
        default { $global:TkS.Err = "Library error: unknown RabbitMQ action $action"; $global:TkS.Class = $global:TkE.General; $global:TkS.Rc = 1; return '' }
    }
    $user = $null; $pass = $null; $head = $null
    $out = Invoke-TkPexec $ns "pod/$pod" '' $cf @('curl', '--config', '-')
    $cf = $null
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.Health) {
            $e = [string]$global:TkS.Err
            if ($e -cmatch 'error: 401') { $global:TkS.Class = $global:TkE.Auth; $global:TkS.Err = "RabbitMQ refused the user name or password from Secret $mns/rabbitmq-auth (HTTP 401)." }
            elseif ($e -cmatch 'error: 404') { $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Err = "RabbitMQ has no queue named '$queue' (HTTP 404)." }
            elseif ($e -cmatch 'Could not resolve|Failed to connect|timed out|Couldn''t connect') { $global:TkS.Class = $global:TkE.Network; $global:TkS.Err = "RabbitMQ's management API at $base cannot be reached from pod $pod. Is RabbitMQ installed (install-rabbitmq)? $e" }
        }
        return ''
    }
    $text = ($out -join "`n")
    switch ($action) {
        'declare' { return "queue $queue is ready" }
        'publish' { return "published $count message(s) to queue $queue" }
        'consume' { return "took $(([regex]::Matches($text, '"payload_encoding"')).Count) message(s) from queue $queue" }
        'depth' {
            $m = [regex]::Match($text, '"messages":([0-9]+)'); $r = [regex]::Match($text, '"messages_ready":([0-9]+)'); $c = [regex]::Match($text, '"consumers":([0-9]+)')
            $mv = if ($m.Success) { $m.Groups[1].Value } else { 'unknown' }
            $rv = if ($r.Success) { $r.Groups[1].Value } else { 'unknown' }
            $cv = if ($c.Success) { $c.Groups[1].Value } else { 'unknown' }
            return "queue=$queue messages=$mv ready=$rv consumers=$cv"
        }
    }
    return ''
}

# --- Autoscaling helpers -------------------------------------------------------------------
# limit VALUE OPTION MAXIMUM [MINIMUM] : see tk_limit.
function Invoke-TkLimit([string[]]$A) {
    $v = $A[0]; $opt = $A[1]; $max = [long]$A[2]
    $min = if ($A.Count -gt 3 -and $A[3]) { [long]$A[3] } else { 0 }
    if ($v -cnotmatch '^[0-9]+$') { Stop-Tk $global:TkE.Args "$opt must be a whole number (got '$v')." }
    if ([long]$v -gt $max) { Stop-Tk $global:TkE.Args "$opt $v is above the safety limit of $max." }
    if ([long]$v -lt $min) { Stop-Tk $global:TkE.Args "$opt $v is below the minimum of $min." }
}
# Invoke-TkWaitReplicas NS DEPLOYMENT OP NUMBER SECONDS : see tk_wait_replicas.
function Invoke-TkWaitReplicas([string[]]$A) {
    $ns = $A[0]; $dep = $A[1]; $op = $A[2]; $want = [int]$A[3]
    $secs = if ($A.Count -gt 4 -and $A[4]) { [int]$A[4] } else { 120 }
    $tf = New-TkTmpFile 'tpl'
    Set-TkFileText $tf '{{or .status.readyReplicas 0}}'
    $waited = 0; $cur = 0
    while ($true) {
        $out = (Invoke-TkKube $false 0 $false @('get', 'deployment', $dep, "--namespace=$ns", '-o', "go-template-file=$tf")) -join ''
        if ($global:TkS.Rc -ne 0) { return '' }
        $t = ($out -replace '\s', ''); if ($t -eq '') { $t = '0' }
        $cur = [int]$t
        $done = switch ($op) { 'ge' { $cur -ge $want } 'le' { $cur -le $want } 'eq' { $cur -eq $want } default { $null } }
        if ($null -eq $done) { $global:TkS.Err = "Library error: unknown comparison $op"; $global:TkS.Rc = 1; return '' }
        if ($done) { break }
        if ($waited -ge $secs) {
            $global:TkS.Err = "Still $cur ready replica(s) after $secs seconds."; $global:TkS.Class = $global:TkE.Timeout; $global:TkS.Rc = 1
            return [string]$cur
        }
        Start-Sleep -Seconds 5; $waited += 5
    }
    return [string]$cur
}
# Invoke-TkPodLoad NS POD URL REQUESTS DURATION RATE : see tk_pod_load.
$global:TkLoadLoop = 'rm -f /tmp/tk-stop-traffic; n=0; end=$(($(date +%s)+$3)); while [ $n -lt $2 ] && [ $(date +%s) -lt $end ] && [ ! -e /tmp/tk-stop-traffic ]; do j=0; while [ $j -lt $4 ] && [ $n -lt $2 ]; do curl -s -o /dev/null -m 5 $1; n=$((n+1)); j=$((j+1)); done; sleep 1; done; echo sent=$n'
function Invoke-TkPodLoad([string[]]$A) {
    $ns = $A[0]; $pod = $A[1]; $url = $A[2]
    if ($url -cmatch '[\s''";|<>`$\\]') { $global:TkS.Err = 'The address contains characters that are not allowed in a load test (spaces, quotes or shell characters).'; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    return (Invoke-TkPexec $ns "pod/$pod" '' '' @('sh', '-c', $global:TkLoadLoop, 'tk', $url, $A[3], $A[4], $A[5]))
}
# Invoke-TkFileLines FILE : number of non-empty lines in a file (0 when it is missing).
function Invoke-TkFileLines([string[]]$A) {
    if (-not (Test-Path -LiteralPath $A[0] -PathType Leaf)) { return '0' }
    return [string]@(Get-Content -LiteralPath $A[0] | Where-Object { $_ -ne '' }).Count
}
# Invoke-TkFileText FILE : print a file (nothing when it is missing).
function Invoke-TkFileText([string[]]$A) {
    if (-not (Test-Path -LiteralPath $A[0] -PathType Leaf)) { return '' }
    return ((Get-Content -LiteralPath $A[0]) -join "`n")
}
# Invoke-TkDurationSeconds VALUE : a duration (90, 90s, 5m, 1h30m, 2d) as seconds.
function Invoke-TkDurationSeconds([string[]]$A) {
    $v = [string](ConvertTo-TkSeconds $A[0])
    if ($v -cnotmatch '^[0-9]+$') { $global:TkS.Err = "Not a duration: $($A[0])"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    return $v
}
# Invoke-TkRatioOk VALUE : succeeds when VALUE is a number between 0 and 1.
function Invoke-TkRatioOk([string[]]$A) {
    if ([string]$A[0] -cnotmatch '^(0|1|0?\.[0-9]+|1\.0|1\.00)$') { Set-TkFnFail }
    return ''
}

# --- TLS endpoints and expiry ----------------------------------------------------------
# Invoke-TkTlsFetch HOST PORT OUTFILE [ADDRESS] [SECONDS] : see tk_tls_fetch.
# Uses .NET, so no extra tool is needed. The certificate is accepted here
# without checks ON PURPOSE: this call only collects what the server presents;
# the caller inspects and verifies the saved file afterwards.
function Invoke-TkTlsFetch([string[]]$A) {
    $h = $A[0]; $port = [int]$A[1]; $out = $A[2]
    $addr = if ($A.Count -gt 3 -and $A[3]) { $A[3] } else { $h }
    $secs = if ($A.Count -gt 4 -and $A[4]) { [int]$A[4] } else { 10 }
    $fail = "${addr}:$port presented no certificate within $secs seconds (not reachable, not a TLS port, or the server refused the name $h)."
    $pems = New-Object System.Collections.ArrayList
    $client = New-Object System.Net.Sockets.TcpClient
    $ssl = $null
    try {
        $ar = $client.BeginConnect($addr, $port, $null, $null)
        if (-not ($ar.AsyncWaitHandle.WaitOne($secs * 1000) -and $client.Connected)) { throw 'no connection' }
        $client.EndConnect($ar)
        $client.ReceiveTimeout = $secs * 1000; $client.SendTimeout = $secs * 1000
        $script:TkTlsChain = New-Object System.Collections.ArrayList
        # This connection only READS the certificates a server presents, the way
        # "openssl s_client -showcerts" does, so that they can be checked
        # afterwards. Nothing else is sent or received over it.
        $cb = [System.Net.Security.RemoteCertificateValidationCallback] {
            param($origin, $certificate, $chain, $errors)
            if ($null -ne $certificate) { [void]$script:TkTlsChain.Add((New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($certificate)).RawData) }
            if ($null -ne $chain) {
                $first = $true
                foreach ($el in $chain.ChainElements) { if ($first) { $first = $false; continue }; [void]$script:TkTlsChain.Add($el.Certificate.RawData) }
            }
            return $true
        }
        $ssl = New-Object System.Net.Security.SslStream($client.GetStream(), $false, $cb)
        $ssl.AuthenticateAsClient($h)
        foreach ($raw in $script:TkTlsChain) {
            [void]$pems.Add("-----BEGIN CERTIFICATE-----`n" + [Convert]::ToBase64String($raw, [System.Base64FormattingOptions]::InsertLineBreaks).Replace("`r", '') + "`n-----END CERTIFICATE-----")
        }
    } catch {
        $pems.Clear()
    } finally {
        if ($null -ne $ssl) { $ssl.Dispose() }
        $client.Close()
    }
    if ($pems.Count -eq 0) { $global:TkS.Err = $fail; $global:TkS.Class = $global:TkE.Network; $global:TkS.Rc = 1; return '' }
    Set-TkFileText $out (($pems -join "`n") + "`n")
    return "presented $($pems.Count) certificate(s)"
}
# Invoke-TkTlsSecretsExpiring NS DAYS : see tk_tls_secrets_expiring.
function Invoke-TkTlsSecretsExpiring([string[]]$A) {
    $rows = Invoke-TkTlsSecretRows @($A[0])
    if ($global:TkS.Rc -ne 0) { return '' }
    $limit = [int]$A[1]
    $lines = New-Object System.Collections.ArrayList
    foreach ($row in @(([string]($rows -join "`n")) -split "`n")) {
        if ($row -eq '') { continue }
        $f = $row -split "`t"
        if ($f.Count -lt 3) { continue }
        if ($f[1] -cnotmatch '^-?[0-9]+$') { [void]$lines.Add(($f[0..2] -join "`t")) }
        elseif ([int]$f[1] -lt $limit) { [void]$lines.Add(($f[0..2] -join "`t")) }
    }
    return ($lines -join "`n")
}

# --- Access tokens (JWT) ---------------------------------------------------------------
# See tk-platform.sh: the token is read from a file, decoded here and never
# printed; the signature is not verified.
function Get-TkJwtPayload([string]$File) {
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { $global:TkS.Err = "Token file not found: $File"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return $null }
    $tok = ([IO.File]::ReadAllText($File) -replace '\s', '')
    if ($tok.StartsWith('Bearer')) { $tok = $tok.Substring(6) }
    $parts = $tok.Split('.')
    $tok = $null
    if ($parts.Count -ne 3 -or $parts[0] -eq '' -or $parts[1] -eq '') { $global:TkS.Err = 'The file does not hold a JWT (three base64url parts separated by dots).'; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 8; return $null }
    $b = $parts[1].Replace('_', '/').Replace('-', '+')
    switch ($b.Length % 4) { 2 { $b += '==' } 3 { $b += '=' } }
    $parts = $null
    try {
        $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b))
        return (ConvertFrom-Json -InputObject $json)
    } catch {
        $global:TkS.Err = 'The middle part of the token is not readable JSON: this is not a JWT access token.'; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 8
        return $null
    }
}
function Format-TkJwtValue($V, [string]$None = '') {
    if ($null -eq $V) { return $None }
    if ($V -is [array]) { return (@($V | ForEach-Object { [string]$_ }) -join ' ') }
    if ($V -is [bool]) { return ([string]$V).ToLowerInvariant() }
    return [string]$V
}
function Invoke-TkJwtClaim([string[]]$A) {
    $p = Get-TkJwtPayload $A[0]
    if ($null -eq $p) { return '' }
    $v = $p
    foreach ($seg in ($A[1] -split '\.')) {
        if ($null -eq $v -or -not ($v.PSObject.Properties[$seg])) { $v = $null; break }
        $v = $v.$seg
    }
    return (Format-TkJwtValue $v '')
}
function Invoke-TkJwtSecondsLeft([string[]]$A) {
    $exp = Invoke-TkJwtClaim @($A[0], 'exp')
    if ($global:TkS.Rc -ne 0) { return '' }
    if ($exp -cnotmatch '^[0-9]+$') { $global:TkS.Err = "The token has no usable 'exp' claim."; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 8; return '' }
    return [string]([long]$exp - [long](Get-TkNowEpoch))
}
function Invoke-TkJwtRows([string[]]$A) {
    $p = Get-TkJwtPayload $A[0]
    if ($null -eq $p) { return '' }
    $now = [long](Get-TkNowEpoch)
    $get = { param($n) if ($p.PSObject.Properties[$n]) { $p.$n } else { $null } }
    $iso = { param($n) [DateTimeOffset]::FromUnixTimeSeconds([long][math]::Floor([double]$n)).UtcDateTime.ToString('yyyy-MM-ddTHH:mm:ssZ') }
    $rows = New-Object System.Collections.ArrayList
    [void]$rows.Add("Issuer (iss)`t" + (Format-TkJwtValue (& $get 'iss') '(none)'))
    [void]$rows.Add("Subject (sub)`t" + (Format-TkJwtValue (& $get 'sub') '(none)'))
    [void]$rows.Add("User name (preferred_username)`t" + (Format-TkJwtValue (& $get 'preferred_username') '(none)'))
    [void]$rows.Add("Client that asked (azp)`t" + (Format-TkJwtValue (& $get 'azp') '(none)'))
    [void]$rows.Add("Audience (aud)`t" + (Format-TkJwtValue (& $get 'aud') '(none)'))
    [void]$rows.Add("Token type (typ)`t" + (Format-TkJwtValue (& $get 'typ') '(none)'))
    [void]$rows.Add("Scope`t" + (Format-TkJwtValue (& $get 'scope') '(none)'))
    $ra = & $get 'realm_access'
    $rr = if ($null -ne $ra -and $ra.PSObject.Properties['roles']) { $ra.roles } else { $null }
    [void]$rows.Add("Realm roles`t" + (Format-TkJwtValue $rr '(none)'))
    $res = & $get 'resource_access'
    if ($null -ne $res -and $res -is [System.Management.Automation.PSCustomObject]) {
        $parts = @()
        foreach ($c in $res.PSObject.Properties) {
            $roles = if ($null -ne $c.Value -and $c.Value.PSObject.Properties['roles']) { @($c.Value.roles | ForEach-Object { [string]$_ }) -join ' ' } else { '' }
            $parts += ($c.Name + ': ' + $roles)
        }
        [void]$rows.Add("Client roles`t" + ($parts -join '; '))
    } else { [void]$rows.Add("Client roles`t(none)") }
    $iat = & $get 'iat'
    [void]$rows.Add("Issued at (iat)`t" + $(if ($null -ne $iat -and "$iat" -match '^[0-9.]+$') { & $iso $iat } else { '(none)' }))
    $exp = & $get 'exp'
    if ($null -ne $exp -and "$exp" -match '^[0-9.]+$') {
        $e = [long][math]::Floor([double]$exp)
        $tail = if ($e -gt $now) { " (in $($e - $now) seconds)" } else { " (EXPIRED $($now - $e) seconds ago)" }
        [void]$rows.Add("Expires at (exp)`t" + (& $iso $exp) + $tail)
    } else { [void]$rows.Add("Expires at (exp)`t(none)") }
    return ($rows -join "`n")
}

# rabbit-connection-secret TO-NAMESPACE : see tk_rabbit_connection_secret.
function Invoke-TkRabbitConnectionSecret([string[]]$A) {
    $to = $A[0]
    $mns = Get-TkCfg 'MESSAGING_NAMESPACE' 'messaging'
    $h = "rabbitmq.$mns.svc.$(Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local')"
    $tf = New-TkTmpFile 'tpl'
    Set-TkFileText $tf ('{"apiVersion":"v1","kind":"Secret","metadata":{"name":"rabbitmq-connection","labels":{"app.kubernetes.io/managed-by":"k8s-platform-toolkit"}},"type":"Opaque","stringData":{"host":{{printf "amqp://%s:%s@' + $h + ':5672/" (index .data "username" | base64decode | urlquery) (index .data "password" | base64decode | urlquery) | printf "%q"}},"curl-config":{{printf "user = %q\n" (printf "%s:%s" (index .data "username" | base64decode) (index .data "password" | base64decode)) | printf "%q"}}}}')
    $mf = (New-TkTmpFile 'rconn') + '.json'
    New-TkPrivateFile $mf
    $json = (Invoke-TkKube $false 0 $false @('get', 'secret', 'rabbitmq-auth', "--namespace=$mns", '-o', "go-template-file=$tf")) -join "`n"
    if ($global:TkS.Rc -ne 0) {
        Remove-Item -LiteralPath $mf -Force -ErrorAction SilentlyContinue
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
    Set-TkFileText $mf $json
    $json = $null
    try {
        if ($global:TkOpt['dry-run']) {
            $o = Invoke-TkKube $false 0 $true @('apply', '-f', $mf, "--namespace=$to", '--field-manager=k8s-platform-toolkit', '--dry-run=server')
            if ($o) { Write-TkErr (@($o) -join "`n") }
            Write-TkErr "DRY RUN: secret/rabbitmq-connection would be written to namespace $to (value hidden)."
            return
        }
        $o = Invoke-TkKube $false 0 $true @('apply', '-f', $mf, "--namespace=$to", '--field-manager=k8s-platform-toolkit')
        if ($o) { Write-Output $o }
    } finally { Remove-Item -LiteralPath $mf -Force -ErrorAction SilentlyContinue }
    Write-TkErr "Done: secret/rabbitmq-connection written to namespace $to (value hidden)."
}

# --- Deployment inventory ---------------------------------------------------------------
# See tk-platform.sh. Rows: time, demonstration, kind, namespace, name.
function Get-TkInventoryLines {
    $f = Get-TkInventoryFile
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return @() }
    return @(Get-Content -LiteralPath $f | Where-Object { $_ -ne '' })
}
# Invoke-TkInventoryRows [DEMO] [NAMESPACE] : "NAMESPACE=RELEASE" lines, newest first, each once.
function Invoke-TkInventoryRows([string[]]$A) {
    $global:TkS.Rc = 0
    $demo = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    $ns = if ($A -and $A.Count -gt 1) { [string]$A[1] } else { '' }
    $lines = @(Get-TkInventoryLines)
    $seen = @{}
    $out = New-Object System.Collections.ArrayList
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $c = $lines[$i] -split "`t"
        if ($c.Count -lt 5 -or $c[2] -cne 'helm-release') { continue }
        if ($demo -ne '' -and $c[1] -cne $demo) { continue }
        if ($ns -ne '' -and $c[3] -cne $ns) { continue }
        $key = $c[3] + '=' + $c[4]
        if (-not $seen.ContainsKey($key)) { $seen[$key] = $true; [void]$out.Add($key) }
    }
    return ($out -join "`n")
}
# Invoke-TkInventoryTable [DEMO] : the inventory rows.
function Invoke-TkInventoryTable([string[]]$A) {
    $global:TkS.Rc = 0
    $demo = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    return (@(Get-TkInventoryLines | Where-Object { $demo -eq '' -or (($_ -split "`t")[1] -ceq $demo) }) -join "`n")
}
# inventory-forget DEMO NAMESPACE NAME : drop the rows of something that was removed.
function Invoke-TkInventoryForget([string[]]$A) {
    if ($global:TkOpt['dry-run']) { return }
    $f = Get-TkInventoryFile
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { return }
    $keep = @(Get-TkInventoryLines | Where-Object { $c = $_ -split "`t"; -not ($c.Count -ge 5 -and $c[1] -ceq $A[0] -and $c[3] -ceq $A[1] -and $c[4] -ceq $A[2]) })
    $text = if ($keep.Count) { ($keep -join "`n") + "`n" } else { '' }
    [IO.File]::WriteAllText($f, $text, (New-Object System.Text.UTF8Encoding($false)))
}

# --- Java applications ------------------------------------------------------------------
# See tk-platform.sh.
function Get-TkJavaApps {
    $base = [IO.Path]::Combine($global:TkRoot, 'applications')
    if (-not (Test-Path -LiteralPath $base -PathType Container)) { return @() }
    return @(Get-ChildItem -LiteralPath $base -Directory |
        Where-Object { Test-Path -LiteralPath ([IO.Path]::Combine($_.FullName, 'pom.xml')) -PathType Leaf } |
        ForEach-Object { $_.Name } | Sort-Object -CaseSensitive)
}
function Invoke-TkJavaApps([string[]]$A) { $global:TkS.Rc = 0; return ((Get-TkJavaApps) -join "`n") }
# Folder of one application, or $null with Err and Class set. Only plain
# application names are accepted, so a name can never point outside the folder.
function Resolve-TkJavaApp([string]$Name) {
    $all = (Get-TkJavaApps) -join ' '
    if ($Name -cnotmatch '^[a-z0-9-]+$') {
        $global:TkS.Err = "'$Name' is not an application name. Applications: $all"; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return $null
    }
    $dir = [IO.Path]::Combine($global:TkRoot, 'applications', $Name)
    if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($dir, 'pom.xml')) -PathType Leaf)) {
        $global:TkS.Err = "There is no application '$Name'. Applications: $all"; $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Rc = 6; return $null
    }
    return $dir
}
function Invoke-TkJavaAppDir([string[]]$A) {
    $d = Resolve-TkJavaApp $A[0]
    if ($null -eq $d) { return '' }
    return $d
}
function Invoke-TkJavaJar([string[]]$A) {
    $d = Resolve-TkJavaApp $A[0]
    if ($null -eq $d) { return '' }
    $jar = [IO.Path]::Combine($d, 'target', "$($A[0]).jar")
    if (-not (Test-Path -LiteralPath $jar -PathType Leaf)) {
        $global:TkS.Err = "applications/$($A[0])/target/$($A[0]).jar does not exist yet. Build it first: build-java-application --name $($A[0])"
        $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Rc = 6; return ''
    }
    return $jar
}
function Test-TkOnWindows { return ($env:OS -eq 'Windows_NT') }
# maven APP GOALS... : run Maven for one application.
function Invoke-TkMaven([string[]]$A) {
    $app = $A[0]
    $dir = Resolve-TkJavaApp $app
    if ($null -eq $dir) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    $pre = @()
    if ($global:TkOpt['use-system-maven']) {
        if (-not (Test-TkHas 'mvn')) { Stop-Tk $global:TkE.Dep 'Maven (mvn) is not installed. Leave out --use-system-maven to use the bundled Maven Wrapper (mvnw).' }
        $tool = 'mvn'; $shown = 'mvn'
    }
    elseif (Test-TkOnWindows) {
        $tool = [IO.Path]::Combine($dir, 'mvnw.cmd'); $shown = $tool
        if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "applications/$app/mvnw.cmd is missing. Restore it with: python3 tools/sync-applications.py" }
    }
    else {
        $wrapper = [IO.Path]::Combine($dir, 'mvnw')
        if (-not (Test-Path -LiteralPath $wrapper -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "applications/$app/mvnw is missing. Restore it with: python3 tools/sync-applications.py" }
        $tool = 'sh'; $pre = @($wrapper); $shown = "sh $wrapper"
    }
    $list = @($pre) + @('--batch-mode', '--no-transfer-progress', '--file', [IO.Path]::Combine($dir, 'pom.xml'))
    $repo = Get-TkCfg 'INTERNAL_MAVEN_REPO_URL'
    if ($global:TkOpt['maven-settings']) {
        $given = [string]$global:TkOpt['maven-settings']
        if (-not (Test-Path -LiteralPath $given -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "Maven settings file not found: $given" }
        $list += @('--settings', $given)
    }
    elseif ($repo) {
        # Send every download to the internal repository. This file holds no password;
        # a repository that needs one is configured in your own settings (--maven-settings).
        $settings = New-TkTmpFile 'maven-settings'
        $url = $repo.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
        $xml = "<settings>`n  <mirrors>`n    <mirror>`n      <id>internal</id>`n      <mirrorOf>*</mirrorOf>`n      <url>$url</url>`n    </mirror>`n  </mirrors>`n</settings>`n"
        [IO.File]::WriteAllText($settings, $xml, (New-Object System.Text.UTF8Encoding($false)))
        $list += @('--settings', $settings)
    }
    if ($global:TkOpt['offline']) { $list += '--offline' }
    if ($global:TkOpt['skip-tests']) { $list += '-DskipTests' }
    $list += @($A | Select-Object -Skip 1)
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
        $tail = @($list | Select-Object -Skip $pre.Count)
        Write-TkErr ('  ' + $shown + ' ' + ($tail -join ' '))
        return
    }
    Write-TkDebug ("run: $shown " + ($list -join ' '))
    $oldRepo = $env:MVNW_REPOURL
    $oldPreference = $ErrorActionPreference
    try {
        # With an internal repository the wrapper downloads Maven itself from there too.
        if ($repo) { $env:MVNW_REPOURL = $repo }
        $ErrorActionPreference = 'Continue'
        & $tool @list
        $rc = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $oldPreference
        $env:MVNW_REPOURL = $oldRepo
    }
    if ($null -eq $rc) { $rc = 0 }
    if ($rc -ne 0) { Stop-Tk $global:TkE.General "Maven failed (exit $rc) for $app. The first line above that starts with [ERROR] says why." }
}
function Invoke-TkJavaImage([string[]]$A) {
    $global:TkS.Rc = 0
    $name = $A[0]
    if ($A.Count -gt 1 -and $A[1]) { return [string]$A[1] }
    $registry = Get-TkCfg 'REGISTRY_HOST'; $acr = Get-TkCfg 'AZURE_CONTAINER_REGISTRY'
    if (-not $registry -and $acr -and $global:TkS.ProfileName -eq 'aks') {
        if ($acr.Contains('.')) { $registry = $acr } else { $registry = "$acr.azurecr.io" }
    }
    if ($registry) { return ($registry.TrimEnd('/') + '/' + $name) }
    return $name
}
function Invoke-TkImageHasRegistry([string[]]$A) {
    $global:TkS.Rc = 0
    $ref = [string]$A[0]
    $slash = $ref.IndexOf('/')
    if ($slash -lt 1) { Set-TkFnFail; return '' }
    $first = $ref.Substring(0, $slash)
    if ($first -ceq 'localhost' -or $first.Contains('.') -or $first.Contains(':')) { return '' }
    Set-TkFnFail
    return ''
}
# need-jdk : see tk-platform.sh.
function Invoke-TkNeedJdk([string[]]$A) {
    $global:TkS.Rc = 0
    $found = Invoke-TkToolAtLeast @('java', '25')
    $ok = ($global:TkS.Rc -eq 0) -and (Test-TkHas 'javac')
    $global:TkS.Rc = 0
    if ($ok) { return }
    if (-not $found) { $found = 'not installed' }
    if ($global:TkOpt['dry-run']) {
        Invoke-TkWarn @("A JDK 25 is needed for the real run (java: $found).")
        return
    }
    Stop-Tk $global:TkE.Dep "A JDK 25 or newer (with javac) is needed to build on this computer (java: $found). Run check-java-version for details, or build inside Docker instead, which needs no JDK: build-java-docker-image."
}
# need-secret NAME ADVICE : see tk-platform.sh.
function Invoke-TkNeedSecret([string[]]$A) {
    if (Test-TkOk @('kn', 'get', 'secret', $A[0], '-o', 'name')) { return }
    Invoke-TkFail @('6', "Secret $($A[0]) is missing in namespace $(Get-TkVal 'NS'). $($A[1])")
}
function Invoke-TkSpringProfile([string[]]$A) {
    $global:TkS.Rc = 0
    switch (Get-TkCfg 'PLATFORM' 'generic') {
        'kind' { return 'kind' }
        'docker-desktop' { return 'kind' }
        'aks' { return 'aks' }
        default { return 'generic' }
    }
}
# warn-replicas NUMBER : see tk-platform.sh.
function Invoke-TkWarnReplicas([string[]]$A) {
    $n = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    if ($n -eq '' -or $n -eq '1') { return }
    Invoke-TkWarn @("This application keeps sign-in sessions in the memory of each pod. With $n replicas a user is signed out whenever a request reaches another pod. Use one replica, or add sticky sessions (a DestinationRule with consistent hashing on the session cookie).")
}

# --- Tokens from Keycloak ---------------------------------------------------------------
# See tk-platform.sh.
function Get-TkRealmInternal([string]$Realm) {
    return "http://keycloak.$(Get-TkCfg 'KEYCLOAK_NAMESPACE' 'identity').svc.$(Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local'):8080/realms/$Realm"
}
function ConvertTo-TkCurlQuoted([string]$Value) { return $Value.Replace('\', '\\').Replace('"', '\"') }
# Print the access, id or refresh token of a token response (JSON text).
function Select-TkToken([string]$Json, [string]$Which) {
    $o = $null
    try { $o = $Json | ConvertFrom-Json } catch { $o = $null }
    $name = "${Which}_token"
    if ($null -ne $o -and ($o.PSObject.Properties.Name -contains $name) -and ($o.$name -is [string])) {
        $global:TkS.Rc = 0
        return [string]$o.$name
    }
    $err = ''; $desc = ''
    if ($null -ne $o) {
        if ($o.PSObject.Properties.Name -contains 'error') { $err = [string]$o.error }
        if ($o.PSObject.Properties.Name -contains 'error_description') { $desc = [string]$o.error_description }
    }
    if (-not $err) { $err = 'no such token in the answer' }
    if ($desc) { $desc = " ($desc)" }
    $global:TkS.Err = "Keycloak did not issue the $Which token: $err$desc."
    $global:TkS.Class = $global:TkE.Auth; $global:TkS.Rc = 10
    return ''
}
function Invoke-TkTokenClient([string[]]$A) {
    $realm = $A[0]; $client = $A[1]; $sns = $A[2]; $ns = $A[3]; $pod = $A[4]
    $scope = if ($A.Count -gt 5) { [string]$A[5] } else { '' }
    $secret = Get-TkSecretText '' "$sns/$client-oidc" 'client-secret' ''
    $cf = "silent`nshow-error`nmax-time = 20`nuser = `"$(ConvertTo-TkCurlQuoted $client):$(ConvertTo-TkCurlQuoted $secret)`"`ndata = `"grant_type=client_credentials`"`n"
    if ($scope) { $cf += "data-urlencode = `"scope=$(ConvertTo-TkCurlQuoted $scope)`"`n" }
    $cf += "url = `"$(Get-TkRealmInternal $realm)/protocol/openid-connect/token`"`n"
    $secret = $null
    $out = Invoke-TkPexec $ns "pod/$pod" '' $cf @('curl', '--config', '-')
    $cf = $null
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.Health) {
            $global:TkS.Class = $global:TkE.Network
            $global:TkS.Err = "Keycloak's token endpoint cannot be reached from pod $pod in namespace $ns. $($global:TkS.Err)"
        }
        return ''
    }
    return (Select-TkToken (($out) -join "`n") 'access')
}
function Invoke-TkTokenUser([string[]]$A) {
    $realm = $A[0]; $client = $A[1]; $sns = $A[2]; $user = $A[3]; $ns = $A[4]; $pod = $A[5]
    $which = if ($A.Count -gt 6 -and $A[6]) { [string]$A[6] } else { 'access' }
    $redirect = if ($A.Count -gt 7) { [string]$A[7] } else { '' }
    if ($user -cnotmatch '^[A-Za-z0-9._@-]+$') { $global:TkS.Err = "'$user' is not a valid user name."; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    $kns = Get-TkCfg 'KEYCLOAK_NAMESPACE' 'identity'
    if (-not $redirect) {
        if ($client -ceq 'java-admin') { $redirect = "https://$(Get-TkCfg 'ADMIN_HOST' 'admin.demo.local')/login/oauth2/code/keycloak" }
        else { $redirect = "https://$(Get-TkCfg 'APPLICATION_HOST' 'app.demo.local')/login/oauth2/code/keycloak" }
    }
    $secret = Get-TkSecretText '' "$sns/$client-oidc" 'client-secret' ''
    $pass = Get-TkSecretText '' "$kns/keycloak-demo-users" $user ''
    # PKCE: a random verifier; the challenge is its SHA-256 hash in base64url.
    $bytes = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $verifier = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = $sha.ComputeHash([Text.Encoding]::ASCII.GetBytes($verifier)) } finally { $sha.Dispose() }
    $challenge = [Convert]::ToBase64String($hash).Replace('+', '-').Replace('/', '_').TrimEnd('=')
    $cf = "data-urlencode = `"username=$(ConvertTo-TkCurlQuoted $user)`"`ndata-urlencode = `"password=$(ConvertTo-TkCurlQuoted $pass)`"`n#---`n" +
        "user = `"$(ConvertTo-TkCurlQuoted $client):$(ConvertTo-TkCurlQuoted $secret)`"`ndata-urlencode = `"code_verifier=$verifier`"`n"
    $secret = $null; $pass = $null; $verifier = $null
    $script = [IO.File]::ReadAllText([IO.Path]::Combine($global:TkCommonDir, 'oidc-login.sh')).Replace("`r`n", "`n")
    $internal = Get-TkRealmInternal $realm
    $out = Invoke-TkPexec $ns "pod/$pod" '' $cf @('sh', '-c', $script, 'tk', $internal, $client, $redirect, $challenge, 'openid profile email')
    $cf = $null
    if ($global:TkS.Rc -ne 0) {
        $e = [string]$global:TkS.Err
        if ($e -cmatch 'error=refused') { $global:TkS.Class = $global:TkE.Auth; $global:TkS.Err = "Keycloak did not sign in user '$user': wrong password in Secret $kns/keycloak-demo-users, a disabled user, or a pending action such as 'update password'." }
        elseif ($e -cmatch 'error=no_form') { $global:TkS.Class = $global:TkE.Validation; $global:TkS.Err = "Keycloak showed no login form for client '$client'. The client may not exist in realm '$realm', or the redirect address $redirect is not registered for it (check-oidc-redirect)." }
        elseif ($e -cmatch 'error=no_answer') { $global:TkS.Class = $global:TkE.Network; $global:TkS.Err = "Keycloak cannot be reached from pod $pod in namespace $ns ($internal). $e" }
        return ''
    }
    return (Select-TkToken (($out) -join "`n") $which)
}
function Invoke-TkTokenClientTo([string[]]$A) {
    $out = $A[0]
    New-TkPrivateFile $out
    $t = Invoke-TkTokenClient @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) { return '' }
    Set-TkFileText $out ($t + "`n")
    return 'token issued'
}
function Invoke-TkTokenUserTo([string[]]$A) {
    $out = $A[0]
    New-TkPrivateFile $out
    $t = Invoke-TkTokenUser @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) { return '' }
    Set-TkFileText $out ($t + "`n")
    return 'token issued'
}
function Invoke-TkPodLocation([string[]]$A) {
    $ns = $A[0]; $pod = $A[1]; $url = $A[2]
    $secs = if ($A.Count -gt 3 -and $A[3]) { [string]$A[3] } else { '10' }
    $out = (Invoke-TkPexec $ns "pod/$pod" '' '' @('curl', '--silent', '--show-error', '--output', '/dev/null', '--max-time', $secs, '--write-out', '%{http_code} %{redirect_url}', $url)) -join ''
    $out = $out -replace "[`r`n]", ''
    if ($global:TkS.Rc -ne 0 -and $global:TkS.Class -eq $global:TkE.Health) { $global:TkS.Rc = 0; return '000 ' }
    if ($global:TkS.Rc -ne 0) { return '' }
    if (-not $out) { $out = '000 ' }
    return $out
}
function Invoke-TkSsoLogoutCheck([string[]]$A) {
    $realm = $A[0]; $client = $A[1]; $sns = $A[2]; $user = $A[3]; $ns = $A[4]; $pod = $A[5]
    $refresh = (Invoke-TkTokenUser @($realm, $client, $sns, $user, $ns, $pod, 'refresh')) -replace "[`r`n]", ''
    if ($global:TkS.Rc -ne 0) { return '' }
    $base = Get-TkRealmInternal $realm
    $secret = Get-TkSecretText '' "$sns/$client-oidc" 'client-secret' ''
    $u = "user = `"$(ConvertTo-TkCurlQuoted $client):$(ConvertTo-TkCurlQuoted $secret)`"`n"
    $r = "data-urlencode = `"refresh_token=$(ConvertTo-TkCurlQuoted $refresh)`"`n"
    # First request: end the session. Second request: try to use the refresh token again.
    $cf = "silent`nshow-error`nmax-time = 20`n" + $u + $r + "output = `"/dev/null`"`nurl = `"$base/protocol/openid-connect/logout`"`n" +
        "next`nsilent`nshow-error`nmax-time = 20`n" + $u + "data = `"grant_type=refresh_token`"`n" + $r + "url = `"$base/protocol/openid-connect/token`"`n"
    $secret = $null; $refresh = $null; $u = $null; $r = $null
    $out = (Invoke-TkPexec $ns "pod/$pod" '' $cf @('curl', '--config', '-')) -join "`n"
    $cf = $null
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.Health) { $global:TkS.Class = $global:TkE.Network; $global:TkS.Err = "Keycloak cannot be reached from pod $pod. $($global:TkS.Err)" }
        return ''
    }
    if ($out -cmatch '"access_token"') {
        $global:TkS.Err = 'After the logout Keycloak still accepted the refresh token: the session was NOT ended.'; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 8; return ''
    }
    if ($out -cmatch 'invalid_grant') { $global:TkS.Rc = 0; return 'refresh token refused after logout (invalid_grant)' }
    $global:TkS.Err = 'Unexpected answer from Keycloak to the refresh attempt after logout.'; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 8
    return ''
}
function Invoke-TkParentDomain([string[]]$A) {
    $global:TkS.Rc = 0
    $h = [string]$A[0]
    if ($h -cmatch '^[^.]+\.(.+\..+)$') { return $Matches[1] }
    return $h
}

# --- Air-gapped installation --------------------------------------------------------------
# See tk-platform.sh.
function Get-TkVersionsRows([string]$Kind) {
    $rows = New-Object System.Collections.ArrayList
    $comp = ''; $f = [ordered]@{}
    $flush = {
        if ($comp -eq '') { return }
        if ($Kind -eq 'all' -and $f.Contains('version')) { [void]$rows.Add(($comp, $f['version'], [string]$f['note']) -join "`t") }
        if ($Kind -eq 'charts' -and $f.Contains('chart') -and $f.Contains('chart_version') -and [string]$f['repo_url'] -ne '') { [void]$rows.Add(($comp, $f['chart'], $f['chart_version'], [string]$f['repo_name'], [string]$f['repo_url']) -join "`t") }
        if ($Kind -eq 'images') {
            foreach ($k in $f.Keys) {
                if ($comp -ceq 'images') { [void]$rows.Add(($k, $f[$k]) -join "`t") }
                elseif ($k -cmatch '(^|_)image$') { [void]$rows.Add(($comp, $f[$k]) -join "`t") }
            }
        }
    }
    foreach ($raw in [IO.File]::ReadAllLines([IO.Path]::Combine((Get-TkConfigDir), 'versions.yaml'))) {
        $line = $raw.TrimEnd("`r")
        if ($line -cmatch '^([A-Za-z0-9_.-]+):[ \t]*(#.*)?$') { & $flush; $comp = $Matches[1]; $f = [ordered]@{}; continue }
        if ($line -cmatch '^  ([A-Za-z0-9_.-]+):(.*)$') {
            $k = $Matches[1]; $v = $Matches[2].Trim()
            if ($v.Length -ge 2 -and $v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
            $f[$k] = $v
        }
    }
    & $flush
    return @($rows)
}
function Invoke-TkVersionsTable([string[]]$A) {
    $global:TkS.Rc = 0
    $kind = if ($A -and $A.Count -gt 0 -and $A[0]) { [string]$A[0] } else { 'all' }
    return ((Get-TkVersionsRows $kind) -join "`n")
}
function Get-TkImageTarget([string]$Registry, [string]$Image) {
    $img = ($Image -split '@')[0]
    $slash = $img.IndexOf('/')
    if ($slash -gt 0) {
        $first = $img.Substring(0, $slash)
        if ($first -ceq 'localhost' -or $first.Contains('.') -or $first.Contains(':')) { $img = $img.Substring($slash + 1) }
    }
    return ($Registry.TrimEnd('/') + '/' + $img)
}
function Invoke-TkImageTarget([string[]]$A) { $global:TkS.Rc = 0; return (Get-TkImageTarget $A[0] $A[1]) }
function Invoke-TkAirgapMap([string[]]$A) {
    if (-not $A -or -not $A[0]) { $global:TkS.Err = 'No internal registry given (REGISTRY_HOST in the profile, or --registry).'; $global:TkS.Class = $global:TkE.Args; $global:TkS.Rc = 2; return '' }
    $global:TkS.Rc = 0
    $out = foreach ($row in (Get-TkVersionsRows 'images')) { $c = $row -split "`t"; if ($c[1]) { ($c[0], $c[1], (Get-TkImageTarget $A[0] $c[1])) -join "`t" } }
    return (@($out) -join "`n")
}
function Invoke-TkAirgapStep([string]$Tool, [string[]]$ArgList) {
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
        Write-TkErr ('  ' + $Tool + ' ' + ($ArgList -join ' '))
        return
    }
    Invoke-TkNativeStream $Tool $ArgList
    if ($global:TkS.Rc -eq 0) { $global:TkS.AirgapOk++ } else { $global:TkS.AirgapBad++; Invoke-TkWarn @("Failed: $Tool " + ($ArgList -join ' ')) }
    $global:TkS.Rc = 0
}
function Complete-TkAirgap([string]$What) {
    if ($global:TkOpt['dry-run']) { return }
    Write-TkErr "${What}: $($global:TkS.AirgapOk) done, $($global:TkS.AirgapBad) failed."
    if ($global:TkS.AirgapBad -ne 0) { Stop-Tk $global:TkE.Partial "${What}: $($global:TkS.AirgapBad) item(s) failed (see the warnings above). Fix the cause and run the script again; finished items are quick the second time." }
}
function Invoke-TkAirgapChartsPull([string[]]$A) {
    $dir = $A[0]
    if (-not (Test-TkHas 'helm')) { Stop-Tk $global:TkE.Dep 'helm: command not found' }
    if (-not $global:TkOpt['dry-run'] -and -not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Force -Path $dir) }
    $global:TkS.AirgapOk = 0; $global:TkS.AirgapBad = 0
    foreach ($row in (Get-TkVersionsRows 'charts')) {
        $c = $row -split "`t"
        if (-not $c[1]) { continue }
        if ($c[4] -clike 'oci://*') { Invoke-TkAirgapStep 'helm' @('pull', ($c[4].TrimEnd('/') + '/' + $c[1]), "--version=$($c[2])", "--destination=$dir") }
        else { Invoke-TkAirgapStep 'helm' @('pull', $c[1], "--repo=$($c[4])", "--version=$($c[2])", "--destination=$dir") }
    }
    Complete-TkAirgap 'Charts'
}
function Invoke-TkAirgapChartsPush([string[]]$A) {
    $dir = $A[0]; $target = $A[1]
    if (-not (Test-TkHas 'helm')) { Stop-Tk $global:TkE.Dep 'helm: command not found' }
    if ($target -cnotlike 'oci://*') { Stop-Tk $global:TkE.Args "The target must be an OCI address such as oci://registry.internal.example.com/charts (got '$target')." }
    $global:TkS.AirgapOk = 0; $global:TkS.AirgapBad = 0
    $files = @()
    if (Test-Path -LiteralPath $dir -PathType Container) { $files = @(Get-ChildItem -LiteralPath $dir -Filter '*.tgz' -File | Sort-Object -Property Name -CaseSensitive -Culture '') }
    if ($files.Count -eq 0) { Stop-Tk $global:TkE.NotFound "No chart archives (*.tgz) in $dir. Run download-required-charts first." }
    foreach ($f in $files) { Invoke-TkAirgapStep 'helm' @('push', ($dir.TrimEnd('/', '\') + '/' + $f.Name), $target) }
    Complete-TkAirgap 'Charts'
}
function Invoke-TkAirgapImages([string[]]$A) {
    $action = $A[0]; $arg = if ($A.Count -gt 1) { [string]$A[1] } else { '' }
    if (-not (Test-TkHas 'docker')) { Stop-Tk $global:TkE.Dep 'docker: command not found' }
    $global:TkS.AirgapOk = 0; $global:TkS.AirgapBad = 0
    if ($action -eq 'load') {
        $files = @()
        if (Test-Path -LiteralPath $arg -PathType Container) { $files = @(Get-ChildItem -LiteralPath $arg -Filter '*.tar' -File | Sort-Object -Property Name -CaseSensitive -Culture '') }
        if ($files.Count -eq 0) { Stop-Tk $global:TkE.NotFound "No image archives (*.tar) in $arg. Run export-image-archives on a computer with internet access first." }
        foreach ($f in $files) { Invoke-TkAirgapStep 'docker' @('load', ('--input=' + $arg.TrimEnd('/', '\') + '/' + $f.Name)) }
        Complete-TkAirgap 'Images'
        return
    }
    if ($action -eq 'save' -and -not $global:TkOpt['dry-run'] -and -not (Test-Path -LiteralPath $arg)) { [void](New-Item -ItemType Directory -Force -Path $arg) }
    if ($action -eq 'mirror' -and -not $arg) { Stop-Tk $global:TkE.Args 'No internal registry given (REGISTRY_HOST in the profile, or --registry).' }
    foreach ($row in (Get-TkVersionsRows 'images')) {
        $img = ($row -split "`t")[1]
        if (-not $img) { continue }
        switch ($action) {
            'pull' { Invoke-TkAirgapStep 'docker' @('pull', $img) }
            'save' { Invoke-TkAirgapStep 'docker' @('save', ('--output=' + $arg + '/' + ($img -replace '[/:@]', '_') + '.tar'), $img) }
            'mirror' {
                $target = Get-TkImageTarget $arg $img
                Invoke-TkAirgapStep 'docker' @('pull', $img)
                Invoke-TkAirgapStep 'docker' @('tag', $img, $target)
                Invoke-TkAirgapStep 'docker' @('push', $target)
            }
            default { Stop-Tk $global:TkE.General "Library error: unknown image action $action" }
        }
    }
    Complete-TkAirgap 'Images'
}
function Get-TkOrdinalSorted([string[]]$Items) {
    # Byte order, like LC_ALL=C sort: both shells list files in the same order.
    $arr = [string[]]@($Items | Where-Object { $_ -ne $null -and $_ -ne '' })
    [Array]::Sort($arr, [StringComparer]::Ordinal)
    return ,$arr
}
function Invoke-TkChartImages([string[]]$A) {
    $global:TkS.Rc = 0
    $r = Invoke-TkNative 'helm' @('template', 'offline', $A[0])
    $found = foreach ($line in ($r.StdOut -split "`n")) { if ($line -cmatch '^[\s-]*image:\s*(.+?)\s*$') { $Matches[1].Replace('"', '').Replace("'", '') } }
    $uniq = [string[]]@(@($found) | Select-Object -Unique)
    return ((Get-TkOrdinalSorted $uniq) -join "`n")
}
function Get-TkBundleFiles([string]$Dir) {
    $root = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('/', '\')
    $rel = foreach ($f in (Get-ChildItem -LiteralPath $root -Recurse -File)) {
        $r = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
        if ($r -cne 'SHA256SUMS' -and $r -cne 'SHA256SUMS.tmp') { $r }
    }
    return (Get-TkOrdinalSorted ([string[]]@($rel)))
}
function Get-TkSha256([string]$Path) { return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
function Invoke-TkAirgapChecksums([string[]]$A) {
    $dir = $A[0]
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { Stop-Tk $global:TkE.NotFound "Folder not found: $dir" }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
        Write-TkErr "  write $dir/SHA256SUMS"
        return
    }
    $files = Get-TkBundleFiles $dir
    $lines = foreach ($r in $files) { (Get-TkSha256 ([IO.Path]::Combine($dir, $r))) + '  ' + $r }
    [IO.File]::WriteAllText([IO.Path]::Combine($dir, 'SHA256SUMS'), ((@($lines) -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
    Write-TkErr "Wrote $dir/SHA256SUMS ($(@($lines).Count) files)."
}
function Invoke-TkAirgapProblems([string[]]$A) {
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    $dir = $A[0].TrimEnd('/', '\')
    $sums = [IO.Path]::Combine($dir, 'SHA256SUMS')
    if (-not (Test-Path -LiteralPath $sums -PathType Leaf)) { return "NO LIST  $dir/SHA256SUMS is missing" }
    $out = New-Object System.Collections.ArrayList
    $listed = New-Object 'System.Collections.Generic.Dictionary[string,bool]' ([StringComparer]::Ordinal)
    foreach ($raw in [IO.File]::ReadAllLines($sums)) {
        $line = $raw.TrimEnd("`r")
        if (-not $line) { continue }
        $i = $line.IndexOf('  ')
        if ($i -lt 1) { [void]$out.Add("INVALID LINE  $line"); continue }
        $sum = $line.Substring(0, $i); $rel = $line.Substring($i + 2)
        # A list must only name files inside the folder.
        if (("/$rel/").Contains('/../') -or $rel.StartsWith('/')) { [void]$out.Add("INVALID NAME  $rel"); continue }
        $listed[$rel] = $true
        $full = [IO.Path]::Combine($dir, $rel)
        if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { [void]$out.Add("MISSING  $rel") }
        elseif ((Get-TkSha256 $full) -cne $sum) { [void]$out.Add("CHANGED  $rel") }
    }
    foreach ($rel in (Get-TkBundleFiles $dir)) { if (-not $listed.ContainsKey($rel)) { [void]$out.Add("NOT LISTED  $rel") } }
    return ($out -join "`n")
}
function Invoke-TkAirgapVerify([string[]]$A) {
    $p = Invoke-TkAirgapProblems $A
    if ($p) { $global:TkS.Err = 'The files do not match their checksum list.'; $global:TkS.Class = $global:TkE.General; $global:TkS.Rc = 1; return '' }
    $global:TkS.Rc = 0
    return ''
}
function Invoke-TkDirFiles([string[]]$A) {
    $global:TkS.Rc = 0
    if (-not (Test-Path -LiteralPath $A[0] -PathType Container)) { return '' }
    return ((Get-TkOrdinalSorted ([string[]]@(Get-ChildItem -LiteralPath $A[0] -Filter $A[1] -File | ForEach-Object { $_.Name }))) -join "`n")
}

function Invoke-TkFirstSet([string[]]$A) {
    $global:TkS.Rc = 0
    foreach ($v in $A) { if ($v) { return [string]$v } }
    Set-TkFnFail
    return ''
}
function Invoke-TkPublicTestImages([string[]]$A) {
    $global:TkS.Rc = 0
    $out = foreach ($k in @('TEST_IMAGE_CURL', 'TEST_IMAGE_BUSYBOX', 'TEST_IMAGE_NETSHOOT')) { if (-not (Get-TkCfg $k)) { "$k is not set" } }
    return (@($out) -join "`n")
}
function Invoke-TkBundleVersionsMatch([string[]]$A) {
    $global:TkS.Rc = 0
    $f = [IO.Path]::Combine($A[0], 'versions.tsv')
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { $global:TkS.Err = "$($A[0])/versions.tsv is missing."; Set-TkFnFail; return '' }
    $have = ([IO.File]::ReadAllText($f)).Replace("`r", '').TrimEnd("`n")
    if ($have -cne ((Get-TkVersionsRows 'all') -join "`n")) { $global:TkS.Err = 'versions.tsv differs from config/versions.yaml.'; Set-TkFnFail }
    return ''
}

# --- Script catalog -------------------------------------------------------------------------
# See tk-platform.sh: lib/common/script-map.tsv has NAME, FOLDER, OPERATION, PURPOSE.
function Get-TkScriptRows([string]$Category, [string]$Text) {
    $words = @(([string]$Text).ToLowerInvariant() -split '[ \t]+' | Where-Object { $_ })
    $rows = New-Object System.Collections.ArrayList
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv'))) {
        $c = $line.Split("`t")
        if ($c.Count -lt 4) { continue }
        $folder = $c[1]; if ($folder.StartsWith('scripts/', [StringComparison]::Ordinal)) { $folder = $folder.Substring(8) }
        $short = $folder -creplace '^[0-9]+-', ''
        if ($Category -and -not $folder.StartsWith($Category, [StringComparison]::Ordinal) -and $short -cne $Category) { continue }
        $hay = ($c[0] + ' ' + $c[3]).ToLowerInvariant(); $hit = $true
        foreach ($w in $words) { if (-not $hay.Contains($w)) { $hit = $false; break } }
        if ($hit) { [void]$rows.Add(@($c[0], $folder, $c[2], $c[3])) }
    }
    return ,$rows
}
function Invoke-TkScriptRows([string[]]$A) {
    $global:TkS.Rc = 0
    $cat = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    $text = if ($A -and $A.Count -gt 1) { [string]$A[1] } else { '' }
    $lines = foreach ($row in (Get-TkScriptRows $cat $text)) { $row -join "`t" }
    return (@($lines) -join "`n")
}
function Invoke-TkIndexProblems([string[]]$A) {
    $global:TkS.Rc = 0
    $out = New-Object System.Collections.ArrayList
    $known = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv'))) {
        $c = $line.Split("`t")
        if ($c.Count -lt 2 -or -not $c[0]) { continue }
        [void]$known.Add("$($c[1])/$($c[0])")
        foreach ($ext in @('sh', 'ps1', 'bat')) {
            $f = [IO.Path]::Combine($global:TkRoot, $c[1].Replace('/', [IO.Path]::DirectorySeparatorChar), "$($c[0]).$ext")
            if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { [void]$out.Add("MISSING FILE  $($c[1])/$($c[0]).$ext") }
        }
    }
    $root = $global:TkRoot.TrimEnd('/', '\')
    $rel = foreach ($f in (Get-ChildItem -LiteralPath ([IO.Path]::Combine($root, 'scripts')) -Recurse -File)) {
        if ($f.Extension -cin @('.sh', '.ps1', '.bat')) { $f.FullName.Substring($root.Length + 1).Replace('\', '/') }
    }
    foreach ($r in (Get-TkOrdinalSorted ([string[]]@($rel)))) {
        $base = $r.Substring(0, $r.LastIndexOf('.'))
        if (-not $known.Contains($base)) { [void]$out.Add("NOT IN THE CATALOG  $base") }
    }
    return ($out -join "`n")
}
$global:TkHelpSections = @('SCRIPT', 'PURPOSE', 'SIMPLE EXPLANATION', 'WHEN TO USE', 'USAGE', 'REQUIRED ARGUMENTS', 'OPTIONAL ARGUMENTS', 'EXAMPLES', 'EXPECTED OUTPUT', 'WHAT IT RUNS', 'SAFETY', 'REQUIRED DEPENDENCIES', 'REQUIRED PERMISSIONS', 'COMMON ERRORS', 'TROUBLESHOOTING', 'RELATED SCRIPTS', 'EXIT CODES', 'DOCUMENTATION')
function Invoke-TkHelpProblems([string[]]$A) {
    $global:TkS.Rc = 0
    $cat = if ($A -and $A.Count -gt 0) { [string]$A[0] } else { '' }
    $out = New-Object System.Collections.ArrayList
    $exe = Get-TkHostExe
    $oldCfg = $env:KUBECONFIG; $env:KUBECONFIG = '/nonexistent/kubeconfig'
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $n = 0
    try {
        foreach ($row in (Get-TkScriptRows $cat '')) {
            $n++
            if ($n % 200 -eq 0) { Write-TkErr "  ... $n scripts checked" }
            $path = [IO.Path]::Combine($global:TkRoot, 'scripts', $row[1], "$($row[0]).ps1")
            $text = @($null | & $exe -NoLogo -NoProfile -NonInteractive -File $path --help 2>&1 | ForEach-Object { [string]$_ })
            if ($LASTEXITCODE -ne 0) { [void]$out.Add("HELP FAILS  $($row[0])"); continue }
            $have = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
            foreach ($l in $text) { foreach ($piece in ($l -split "`r?`n")) { [void]$have.Add($piece) } }
            $missing = @($global:TkHelpSections | Where-Object { -not $have.Contains($_) })
            if ($missing.Count -gt 0) { [void]$out.Add("SECTION MISSING  $($row[0]): $($missing -join ', ')") }
        }
    } finally { $ErrorActionPreference = $old; $env:KUBECONFIG = $oldCfg }
    return ($out -join "`n")
}

# --- Test suites ----------------------------------------------------------------------------
# See tk-platform.sh for the meaning of PASS, WARNING, FAIL and NOT RUN.
function Get-TkTestDir { return [IO.Path]::Combine($global:TkRoot, 'output', 'test-results') }
function Invoke-TkSuiteBegin([string[]]$A) {
    $global:TkS.Suite = @{ Name = $A[0]; N = 0; Pass = 0; Fail = 0; Warn = 0; NotRun = 0; NA = 0; Log = ''; LogShort = '' }
    try {
        [void][IO.Directory]::CreateDirectory([IO.Path]::Combine((Get-TkTestDir), $A[0]))
        [IO.File]::WriteAllText([IO.Path]::Combine((Get-TkTestDir), "$($A[0]).tsv"), '')
    } catch { Stop-Tk $global:TkE.General "Cannot write into $(Get-TkTestDir)" }
    Write-Output "TEST SUITE: $($A[1])"
    Write-Output ''
}
function Add-TkSuiteRecord([string]$Title, [string]$Result, [string]$Detail) {
    $s = $global:TkS.Suite
    [IO.File]::AppendAllText([IO.Path]::Combine((Get-TkTestDir), "$($s.Name).tsv"), "$($s.Name)`t$Title`t$Result`t$Detail`n", (New-Object System.Text.UTF8Encoding($false)))
    switch -CaseSensitive ($Result) { 'PASS' { $s.Pass++ } 'WARNING' { $s.Warn++ } 'NOT RUN' { $s.NotRun++ } 'INCOMPLETE' { $s.NotRun++ } 'N/A' { $s.NA++ } default { $s.Fail++ } }
    if ($Detail) { Write-Output ("{0,-10} {1}  ({2})" -f $Result, $Title, $Detail) } else { Write-Output ("{0,-10} {1}" -f $Result, $Title) }
}
function New-TkSuiteLog([string]$Name) {
    $s = $global:TkS.Suite
    $s.N++
    $file = ('{0:00}-{1}.log' -f $s.N, $Name)
    $s.Log = [IO.Path]::Combine((Get-TkTestDir), $s.Name, $file)
    $s.LogShort = "output/test-results/$($s.Name)/$file"
}
function Invoke-TkSuiteTest([string[]]$A) {
    $title = $A[0]; $name = $A[1]; $rest = @($A | Select-Object -Skip 2)
    $path = Get-TkScriptPath $name
    Set-TkCallEnv
    New-TkSuiteLog $name
    $s = $global:TkS.Suite
    Write-TkDebug ("test: $name " + ($rest -join ' '))
    $exe = Get-TkHostExe
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { $out = @($null | & $exe -NoLogo -NoProfile -NonInteractive -File $path @rest 2>&1 | ForEach-Object { [string]$_ }); $rc = $LASTEXITCODE } finally { $ErrorActionPreference = $old }
    if ($null -eq $rc) { $rc = 0 }
    [IO.File]::WriteAllLines($s.Log, [string[]]$out)
    # A test that is itself a suite reports its own totals.
    $inner = ''
    foreach ($l in $out) { foreach ($piece in ($l -split "`r?`n")) { if (-not $inner -and $piece -cmatch '^RESULT: [A-Z]* *\((.*)\)$') { $inner = $Matches[1] } } }
    $pre = if ($inner) { "$inner, " } else { '' }
    switch ($rc) {
        0 { Add-TkSuiteRecord $title 'PASS' $inner }
        19 { Add-TkSuiteRecord $title 'INCOMPLETE' "${pre}some tests could not be carried out here, see $($s.LogShort)" }
        20 { Add-TkSuiteRecord $title 'WARNING' "passed with warnings, see $($s.LogShort)" }
        3 { Add-TkSuiteRecord $title 'NOT RUN' "a required tool is not installed, see $($s.LogShort)" }
        4 { Add-TkSuiteRecord $title 'NOT RUN' 'the cluster did not answer' }
        5 { Add-TkSuiteRecord $title 'NOT RUN' "this account is not allowed to run the test, see $($s.LogShort)" }
        6 { Add-TkSuiteRecord $title 'NOT RUN' "the part under test was not found (not installed, or another namespace), see $($s.LogShort)" }
        16 { Add-TkSuiteRecord $title 'N/A' "does not apply to this environment, see $($s.LogShort)" }
        130 { Stop-Tk 130 'Stopped.' }
        default {
            Add-TkSuiteRecord $title 'FAIL' "${pre}exit code $rc, see $($s.LogShort)"
            $shown = 0
            foreach ($l in $out) { foreach ($piece in ($l -split "`r?`n")) { if ($shown -lt 5 -and $piece -cmatch '^(\[FAIL\]|ERROR |FAIL )') { Write-Output ('           ' + $piece); $shown++ } } }
        }
    }
}
function Invoke-TkSuiteKit([string[]]$A) {
    $action = $A[0]; $title = $A[1]; $arg = if ($A.Count -gt 2) { [string]$A[2] } else { '' }
    New-TkSuiteLog $action
    $s = $global:TkS.Suite
    [IO.File]::WriteAllText($s.Log, '')
    $r = Invoke-TkTestkit $action $s.Log $arg
    $detail = [string]$r.Detail
    if ($r.Result -cne 'PASS' -and $r.Result -cne 'NOT RUN' -and $r.Result -cne 'N/A') { $detail = $(if ($detail) { "$detail, " } else { '' }) + "see $($s.LogShort)" }
    Add-TkSuiteRecord $title $r.Result $detail
}
function Invoke-TkSuiteEnd([string[]]$A) {
    $s = $global:TkS.Suite
    $total = $s.Pass + $s.Warn + $s.Fail + $s.NotRun + $s.NA
    $result = 'PASS'; $code = 0
    if ($s.Fail -gt 0) { $result = 'FAIL'; $code = $global:TkE.Health }
    elseif ($s.NotRun -gt 0) { $result = 'INCOMPLETE'; $code = $global:TkE.Partial }
    elseif ($s.Warn -gt 0) { $result = 'WARNING'; if ($global:TkOpt['fail-on-warning']) { $code = $global:TkE.Warning } }
    try { [IO.File]::WriteAllText([IO.Path]::Combine((Get-TkTestDir), "$($s.Name).status"), ("$result`t$total`t$($s.Pass)`t$($s.Warn)`t$($s.Fail)`t$($s.NotRun)`t$($s.NA)`t" + (Get-TkNowIso) + "`n"), (New-Object System.Text.UTF8Encoding($false))) } catch { }
    Write-Output ''
    $na = if ($s.NA -gt 0) { ", not applicable $($s.NA)" } else { '' }
    Write-Output "RESULT: $result   (tests ${total}: passed $($s.Pass), warnings $($s.Warn), failed $($s.Fail), not run $($s.NotRun)$na)"
    if ($s.NotRun -gt 0) { Write-Output 'NOT RUN means the test could not be carried out here. It says nothing about whether the tested part works.' }
    Write-TkErr "Details: output/test-results/$($s.Name).tsv and the logs in output/test-results/$($s.Name)/"
    exit $code
}
function Add-TkKitLog([string]$Log, [string[]]$Lines) { if ($Lines -and $Lines.Count) { [IO.File]::AppendAllText($Log, (($Lines -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false))) } }
function Get-TkProjectFiles([string[]]$Extensions, [string[]]$SkipTop) {
    $root = $global:TkRoot.TrimEnd('/', '\')
    $rel = foreach ($f in (Get-ChildItem -LiteralPath $root -Recurse -File -Force)) {
        if ($f.Extension -cnotin $Extensions) { continue }
        $r = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
        $parts = $r.Split('/')
        if ($SkipTop -ccontains $parts[0]) { continue }
        $skip = $false
        foreach ($d in $parts) { if ($d -ceq '.git' -or $d -ceq 'target' -or $d -ceq 'node_modules') { $skip = $true; break } }
        if (-not $skip) { $r }
    }
    return (Get-TkOrdinalSorted ([string[]]@($rel)))
}
# Arguments to render a chart the way the chart tests do (see tk__kit_render).
function Get-TkKitRenderArgs([string]$Chart, [string]$Extra) {
    $a = @('template', 'test-release', $Chart, '--namespace', 'demo')
    $ci = [IO.Path]::Combine($Chart, 'ci', 'test-values.yaml')
    if (Test-Path -LiteralPath $ci -PathType Leaf) { $a += @('--values', $ci) }
    if ($Extra) { $a += @('--values', $Extra) }
    return ,$a
}
# One built-in check. Returns @{ Result = 'PASS' | 'FAIL' | 'NOT RUN'; Detail = text }.
function Invoke-TkTestkit([string]$Action, [string]$Log, [string]$Arg) {
    $root = $global:TkRoot
    $notHere = @{ Result = 'N/A'; Detail = 'a Bash check: it runs with the .sh version of this script (Linux, macOS, CI)' }
    switch -CaseSensitive ($Action) {
        { $_ -cin @('bash-syntax', 'shellcheck', 'bats', 'help-parity') } { return $notHere }
        { $_ -cin @('powershell-syntax', 'pester', 'psscriptanalyzer', 'batch') } {
            $exe = Get-TkHostExe
            $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try { $out = @($null | & $exe -NoLogo -NoProfile -NonInteractive -File ([IO.Path]::Combine($root, 'tests', 'pester', 'run.ps1')) $Action 2>&1 | ForEach-Object { [string]$_ }); $rc = $LASTEXITCODE } finally { $ErrorActionPreference = $old }
            Add-TkKitLog $Log $out
            $last = if ($out.Count) { $out[-1] } else { '' }
            if ($rc -eq 0) { return @{ Result = 'PASS'; Detail = $last } }
            if ($rc -eq 3) { return @{ Result = 'NOT RUN'; Detail = $last } }
            if ($rc -eq 16) { return @{ Result = 'N/A'; Detail = $last } }
            return @{ Result = 'FAIL'; Detail = $(if ($last) { $last } else { 'failed' }) }
        }
        { $_ -cin @('helm-lint', 'helm-template', 'helm-unittest') } {
            if (-not (Test-TkHas 'helm')) { return @{ Result = 'NOT RUN'; Detail = 'helm is not installed' } }
            $standalone = Test-TkHas 'helm-unittest'
            if ($Action -ceq 'helm-unittest' -and -not $standalone -and -not ((Invoke-TkNative 'helm' @('plugin', 'list')).StdOut -cmatch '(?m)^unittest')) { return @{ Result = 'NOT RUN'; Detail = 'the helm unittest plugin is not installed' } }
            $n = 0; $bad = 0
            foreach ($c in (Get-ChildItem -LiteralPath ([IO.Path]::Combine($root, 'helm')) -Directory | Sort-Object -Property Name -CaseSensitive -Culture '')) {
                if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($c.FullName, 'Chart.yaml')) -PathType Leaf)) { continue }
                $n++
                if ($Action -ceq 'helm-lint') {
                    $r = Invoke-TkNative 'helm' @('lint', $c.FullName); Add-TkKitLog $Log @($r.StdOut, $r.StdErr)
                    if ($r.ExitCode -ne 0) { $bad++; Add-TkKitLog $Log @("FAILED: $($c.FullName)") }
                } elseif ($Action -ceq 'helm-template') {
                    $r = Invoke-TkNative 'helm' (Get-TkKitRenderArgs $c.FullName '')
                    if ($r.ExitCode -ne 0) { $bad++; Add-TkKitLog $Log @($r.StdErr, "FAILED: $($c.FullName) (default values)") }
                    foreach ($f in @(Get-ChildItem -LiteralPath $c.FullName -Filter 'values-*.yaml' -File | Sort-Object -Property Name -CaseSensitive -Culture '')) {
                        $r = Invoke-TkNative 'helm' (Get-TkKitRenderArgs $c.FullName $f.FullName)
                        if ($r.ExitCode -ne 0) { $bad++; Add-TkKitLog $Log @($r.StdErr, "FAILED: $($c.FullName) ($($f.FullName))") }
                    }
                } else {
                    $r = if ($standalone) { Invoke-TkNative 'helm-unittest' @($c.FullName) } else { Invoke-TkNative 'helm' @('unittest', $c.FullName) }
                    Add-TkKitLog $Log @($r.StdOut, $r.StdErr)
                    if ($r.ExitCode -ne 0) { $bad++ }
                }
            }
            if ($bad -eq 0) { return @{ Result = 'PASS'; Detail = "$n charts" } }
            return @{ Result = 'FAIL'; Detail = "$bad problem(s) in $n charts" }
        }
        'schema' {
            if (-not (Test-TkHas 'helm')) { return @{ Result = 'NOT RUN'; Detail = 'helm is not installed' } }
            if (-not (Test-TkHas 'kubeconform')) { return @{ Result = 'NOT RUN'; Detail = 'kubeconform is not installed (schema check without a cluster); with a cluster use the deploy scripts with --dry-run' } }
            $n = 0; $bad = 0
            foreach ($c in (Get-ChildItem -LiteralPath ([IO.Path]::Combine($root, 'helm')) -Directory | Sort-Object -Property Name -CaseSensitive -Culture '')) {
                if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($c.FullName, 'Chart.yaml')) -PathType Leaf)) { continue }
                $n++
                $r = Invoke-TkNative 'helm' (Get-TkKitRenderArgs $c.FullName '')
                $out = @($r.StdOut | & kubeconform -strict -ignore-missing-schemas -summary - 2>&1 | ForEach-Object { [string]$_ })
                if ($LASTEXITCODE -ne 0) { $bad++ }
                Add-TkKitLog $Log $out
            }
            if ($bad -eq 0) { return @{ Result = 'PASS'; Detail = "$n charts (custom resources without a public schema are skipped by kubeconform)" } }
            return @{ Result = 'FAIL'; Detail = "$bad of $n charts have schema errors" }
        }
        'catalog' {
            $py = if (Test-TkHas 'python3') { 'python3' } elseif (Test-TkHas 'python') { 'python' } else { '' }
            if (-not $py) { return @{ Result = 'NOT RUN'; Detail = 'python is not installed (only needed to regenerate scripts)' } }
            if ((Invoke-TkNative $py @('-c', 'import yaml')).ExitCode -ne 0) { return @{ Result = 'NOT RUN'; Detail = 'the Python package PyYAML is not installed' } }
            $bad = 0
            foreach ($cmd in @(@('generate.py', '--check'), @('check-references.py'), @('sync-applications.py', '--check'))) {
                $r = Invoke-TkNative $py (@([IO.Path]::Combine($root, 'tools', $cmd[0])) + @($cmd | Select-Object -Skip 1))
                Add-TkKitLog $Log @($r.StdOut, $r.StdErr)
                if ($r.ExitCode -ne 0) { $bad++; break }
            }
            if ($bad -eq 0) { return @{ Result = 'PASS'; Detail = 'scripts, catalog and shared application files match the registry' } }
            return @{ Result = 'FAIL'; Detail = 'generated files differ from the registry' }
        }
        'catalog-files' {
            $out = Invoke-TkIndexProblems @()
            if (-not $out) { return @{ Result = 'PASS'; Detail = "$(@([IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv')) | Where-Object { $_ }).Count) scripts" } }
            Add-TkKitLog $Log @($out)
            return @{ Result = 'FAIL'; Detail = "$(@($out -split "`n").Count) problem(s)" }
        }
        'help' {
            $out = Invoke-TkHelpProblems @($Arg)
            if (-not $out) { return @{ Result = 'PASS'; Detail = "$((Get-TkScriptRows $Arg '').Count) scripts" } }
            Add-TkKitLog $Log @($out)
            return @{ Result = 'FAIL'; Detail = "$(@($out -split "`n").Count) problem(s)" }
        }
        'no-private-keys' {
            $hits = New-Object System.Collections.ArrayList
            foreach ($r in (Get-TkProjectFiles @('.pem', '.key', '.yaml', '.yml', '.json', '.env', '.properties', '.p12', '.jks', '.crt', '.txt', '.md') @('output', 'secrets', 'certificates', 'backups', 'reports'))) {
                $text = [IO.File]::ReadAllText([IO.Path]::Combine($root, $r))
                if ($text -cmatch '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----') { [void]$hits.Add($r) }
            }
            if ($hits.Count -eq 0) { return @{ Result = 'PASS'; Detail = '' } }
            Add-TkKitLog $Log ([string[]]$hits)
            return @{ Result = 'FAIL'; Detail = "$($hits.Count) file(s) contain a private key" }
        }
        'no-latest-tags' {
            $hits = New-Object System.Collections.ArrayList
            foreach ($r in (Get-TkProjectFiles @('.yaml', '.yml') @())) {
                $top = $r.Split('/')[0]
                if ($top -cnotin @('helm', 'manifests', 'config')) { continue }
                $i = 0
                foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($root, $r))) {
                    $i++
                    if ($line -cmatch '^[\s-]*(image|tag):\s*["'']?([^\s"''#]+:)?latest["'']?\s*(#.*)?$') { [void]$hits.Add("${r}:${i}:$line") }
                }
            }
            if ($hits.Count -eq 0) { return @{ Result = 'PASS'; Detail = '' } }
            Add-TkKitLog $Log ([string[]]$hits)
            return @{ Result = 'FAIL'; Detail = "$($hits.Count) line(s) use the tag latest" }
        }
        'e2e' {
            if (-not (Test-TkHas 'npx')) { return @{ Result = 'NOT RUN'; Detail = 'Node.js (npx) is not installed' } }
            if (-not $env:TK_E2E_BASE_URL) { return @{ Result = 'NOT RUN'; Detail = 'TK_E2E_BASE_URL is not set: the browser tests need a running demonstration (see tests/e2e/README.md)' } }
            $dir = [IO.Path]::Combine($root, 'tests', 'e2e')
            if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($dir, 'node_modules', '@playwright')) -PathType Container)) { return @{ Result = 'NOT RUN'; Detail = 'Playwright is not installed in tests/e2e (see tests/e2e/README.md)' } }
            Push-Location -LiteralPath $dir
            $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try { $out = @($null | & npx --no-install playwright test 2>&1 | ForEach-Object { [string]$_ }); $rc = $LASTEXITCODE } finally { $ErrorActionPreference = $old; Pop-Location }
            Add-TkKitLog $Log $out
            if ($rc -eq 0) { return @{ Result = 'PASS'; Detail = '' } }
            return @{ Result = 'FAIL'; Detail = 'browser tests failed' }
        }
        default { Stop-Tk $global:TkE.General "Library error: unknown built-in check $Action" }
    }
}
function Get-TkTestFiles([string]$Pattern) {
    $dir = Get-TkTestDir
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return ,@() }
    $names = Get-TkOrdinalSorted ([string[]]@(Get-ChildItem -LiteralPath $dir -Filter $Pattern -File | ForEach-Object { $_.FullName }))
    return ,$names
}
function Invoke-TkTestRows([string[]]$A) {
    $global:TkS.Rc = 0
    $rows = foreach ($f in (Get-TkTestFiles '*.tsv')) { [IO.File]::ReadAllLines($f) | Where-Object { $_ } }
    return (@($rows) -join "`n")
}
function Invoke-TkTestSummaryRows([string[]]$A) {
    $global:TkS.Rc = 0
    $rows = foreach ($f in (Get-TkTestFiles '*.status')) { ([IO.Path]::GetFileNameWithoutExtension($f)) + "`t" + (@([IO.File]::ReadAllLines($f))[0]) }
    return (@($rows) -join "`n")
}
function Invoke-TkScriptHelp([string[]]$A) {
    $dir = ''
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv'))) {
        $c = $line.Split("`t")
        if ($c.Count -ge 2 -and $c[0] -ceq $A[0]) { $dir = $c[1]; break }
    }
    if (-not $dir) { Stop-Tk $global:TkE.NotFound "No script is called $($A[0]). Find the right name with search-scripts." }
    $path = [IO.Path]::Combine($global:TkRoot, $dir.Replace('/', [IO.Path]::DirectorySeparatorChar), "$($A[0]).ps1")
    $exe = Get-TkHostExe
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & $exe -NoLogo -NoProfile -File $path $A[1] } finally { $ErrorActionPreference = $old }
}
