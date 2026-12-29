# =============================================================================
# Tk.Kube.ps1 - safe wrappers around kubectl.
#
#   * the context and namespace are always passed explicitly to kubectl; the
#     active kubeconfig context is never changed behind the user's back
#   * every failure is classified into a meaningful exit code with a hint
#   * change operations show the target first and support --dry-run
# =============================================================================

function Get-TkContextName {
    if ($global:TkOpt['context']) { return [string]$global:TkOpt['context'] }
    if (-not $global:TkS.CtxCache) {
        $c = ''
        if (Test-TkHas 'kubectl') {
            $a = @(); if ($global:TkOpt['kubeconfig']) { $a += "--kubeconfig=$($global:TkOpt['kubeconfig'])" }
            $a += @('config', 'current-context')
            $r = Invoke-TkNative 'kubectl' $a
            if ($r.ExitCode -eq 0) { $c = $r.StdOut.Trim() }
        }
        if (-not $c) { $c = 'unknown' }
        $global:TkS.CtxCache = $c
    }
    return $global:TkS.CtxCache
}
function Get-TkEffectiveNamespace {
    if ($global:TkOpt['namespace']) { return [string]$global:TkOpt['namespace'] }
    if (-not $global:TkS.NsCache) {
        $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 1 @('config', 'view', '--minify', '-o', 'jsonpath={..namespace}'))
        $n = ''; if ($r.ExitCode -eq 0) { $n = $r.StdOut.Trim() }
        if (-not $n) { $n = 'default' }
        $global:TkS.NsCache = $n
    }
    return $global:TkS.NsCache
}
function Get-TkNsLabel {
    if ($global:TkOpt['all-namespaces']) { return '(all namespaces)' }
    if ($global:TkOpt['namespace']) { return [string]$global:TkOpt['namespace'] }
    if (Test-TkHas 'kubectl') { return (Get-TkEffectiveNamespace) }
    return 'default'
}
function Get-TkServerUrl {
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 1 @('config', 'view', '--minify', '-o', 'jsonpath={.clusters[0].cluster.server}'))
    if ($r.ExitCode -eq 0) { return $r.StdOut.Trim() }
    return ''
}

# Get-TkKubeArgs NSD MODE ARGS : full kubectl argument list.
#   NSD  $true = add the namespace flags      MODE 0 = short request
function Get-TkKubeArgs([bool]$Nsd, [int]$Mode, [string[]]$A) {
    $out = New-Object System.Collections.ArrayList
    if ($global:TkOpt['kubeconfig']) { [void]$out.Add("--kubeconfig=$($global:TkOpt['kubeconfig'])") }
    if ($global:TkOpt['context']) { [void]$out.Add("--context=$($global:TkOpt['context'])") }
    if ($Mode -eq 0) { [void]$out.Add("--request-timeout=$(Get-TkCfg 'REQUEST_TIMEOUT' '30')s") }
    $rest = @($A)
    if ($rest.Count -gt 0) { [void]$out.Add($rest[0]) }
    if ($Nsd) {
        if ($global:TkOpt['all-namespaces']) { [void]$out.Add('--all-namespaces') }
        elseif ($global:TkOpt['namespace']) { [void]$out.Add("--namespace=$($global:TkOpt['namespace'])") }
    }
    for ($i = 1; $i -lt $rest.Count; $i++) { [void]$out.Add($rest[$i]) }
    return ,[string[]]$out.ToArray([string])
}
function Get-TkKubeClass([string]$E) {
    $t = $global:TkE
    if ($E -cmatch 'x509:|certificate has expired|certificate signed by unknown authority|tls: |certificate is not valid') { return $t.Tls }
    if ($E -cmatch 'Unauthorized|You must be logged in|provide credentials|getting credentials|AADSTS|kubelogin|token has expired|invalid bearer token') { return $t.Auth }
    if ($E -cmatch 'Forbidden|forbidden:|is forbidden') { return $t.Perm }
    if ($E -cmatch "Unable to connect to the server|connection refused|was refused|no such host|i/o timeout|dial tcp|TLS handshake timeout|couldn't get current server API group list|Client\.Timeout exceeded|ServiceUnavailable|No connection could be made|actively refused") { return $t.Cluster }
    if ($E -cmatch 'context was not found|does not exist in|no context exists|current-context is not set|invalid configuration|no configuration has been provided') { return $t.Config }
    if ($E -cmatch 'command not found|executable file not found') { return $t.Dep }
    if ($E -cmatch "NotFound|not found|doesn't have a resource type|no matches for kind|could not find the requested resource") { return $t.NotFound }
    if ($E -cmatch 'AlreadyExists|already exists|the object has been modified|Conflict') { return $t.Conflict }
    if ($E -cmatch 'timed out|Timeout|deadline exceeded') { return $t.Timeout }
    if ($E -cmatch 'error validating|is invalid|Invalid value|unknown field|strict decoding error|admission webhook|BadRequest') { return $t.Validation }
    return $t.General
}
function Write-TkKubeHint([int]$Class) {
    $t = $global:TkE
    if ([string]$global:TkS.Err -cmatch 'Metrics API not available') {
        Write-TkErr 'HINT: this cluster has no working Metrics Server, so there are no usage numbers. Run check-metrics-server; install it with install-metrics-server.'
        return
    }
    if ($Class -eq $t.Cluster) { Write-TkErr 'HINT: the cluster did not answer. Run check-cluster-access and check-kubeconfig.' }
    elseif ($Class -eq $t.Perm) { Write-TkErr 'HINT: your account is not allowed to do this. Run check-user-permission to see what you may do.' }
    elseif ($Class -eq $t.NotFound) { Write-TkErr 'HINT: nothing with that name was found. Check the name, the --namespace and the --context.' }
    elseif ($Class -eq $t.Auth) { Write-TkErr 'HINT: sign-in problem. Refresh your credentials (AKS: azure-login, then get-aks-credentials).' }
    elseif ($Class -eq $t.Tls) { Write-TkErr 'HINT: TLS or certificate problem. Run diagnose-certificate.' }
    elseif ($Class -eq $t.Timeout) { Write-TkErr 'HINT: the operation took too long. Try a larger --timeout and check get-cluster-events.' }
    elseif ($Class -eq $t.Config) { Write-TkErr 'HINT: kubeconfig or context problem. Run list-contexts and validate-context.' }
    elseif ($Class -eq $t.Conflict) { Write-TkErr 'HINT: the resource already exists or was changed by someone else. Read it again before retrying.' }
    elseif ($Class -eq $t.Validation) { Write-TkErr 'HINT: the API server rejected the request as invalid. Read the message above; --dry-run shows the same check safely.' }
}
# Invoke-TkKube NSD MODE ABORT ARGS : run kubectl and print its output.
#   ABORT $true  = print the error and exit with the classified code
#         $false = keep details in $TkS.Rc, $TkS.Err, $TkS.Class
function Invoke-TkKube([bool]$Nsd, [int]$Mode, [bool]$Abort, [string[]]$A) {
    $full = Get-TkKubeArgs $Nsd $Mode $A
    $global:TkS.Err = ''
    if ($Mode -eq 1) {
        Invoke-TkNativeStream 'kubectl' $full
    } else {
        $r = Invoke-TkNative 'kubectl' $full
        $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
        if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    }
    if ($global:TkS.Rc -ne 0) {
        $global:TkS.Class = Get-TkKubeClass $global:TkS.Err
        if ($global:TkS.Rc -eq 127) { $global:TkS.Class = $global:TkE.Dep }
        if ($Abort) {
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            Write-TkKubeHint $global:TkS.Class
            exit $global:TkS.Class
        }
        return
    }
    if ($global:TkS.Err -and -not $global:TkS.QuietErr) { Write-TkErr $global:TkS.Err }
}
# Verbs: K = cluster-scoped, Kn = namespaced, *stream = interactive/long running.
function Invoke-TkK([string[]]$A) { Invoke-TkKube $false 0 $true $A }
function Invoke-TkKn([string[]]$A) { Invoke-TkKube $true 0 $true $A }
function Invoke-TkKstream([string[]]$A) { Invoke-TkKube $false 1 $true $A }
function Invoke-TkKnstream([string[]]$A) { Invoke-TkKube $true 1 $true $A }
function Invoke-TkKlong([string[]]$A) { Invoke-TkKube $false 2 $true $A }
function Invoke-TkKnlong([string[]]$A) { Invoke-TkKube $true 2 $true $A }
function Invoke-TkKTry([string[]]$A) { Invoke-TkKube $false 0 $false $A }
function Invoke-TkKnTry([string[]]$A) { Invoke-TkKube $true 0 $false $A }

# Invoke-TkProbe (TYPE, ARGS...) : run something, return its stdout as one
# string; never aborts. Details in $TkS.Rc, $TkS.Err, $TkS.Class.
function Invoke-TkProbe([string[]]$A) {
    $kind = $A[0]; $rest = @($A | Select-Object -Skip 1)
    $global:TkS.Err = ''; $global:TkS.Rc = 0; $global:TkS.Class = $global:TkE.General
    $out = ''
    switch ($kind) {
        'k' { $out = (Invoke-TkKube $false 0 $false $rest) -join "`n" }
        'kn' { $out = (Invoke-TkKube $true 0 $false $rest) -join "`n" }
        { $_ -in 'tpl', 'ctpl' } {
            $tf = New-TkTmpFile 'tpl'
            Set-TkFileText $tf $rest[0]
            $get = @('get') + @($rest | Select-Object -Skip 1) + @("-o", "go-template-file=$tf")
            # A field that does not exist prints as "<no value>"; treat it as empty.
            $out = ((Invoke-TkKube ($kind -eq 'tpl') 0 $false $get) -join "`n").Replace('<no value>', '')
        }
        'ktpl' {
            $tf = New-TkTmpFile 'tpl'
            Set-TkFileText $tf $rest[0]
            $out = ((Invoke-TkKube $false 0 $false (@($rest | Select-Object -Skip 1) + @('-o', "go-template-file=$tf"))) -join "`n").Replace('<no value>', '')
        }
        'x' {
            $r = Invoke-TkNative $rest[0] @($rest | Select-Object -Skip 1)
            $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr; $out = $r.StdOut
            if ($r.ExitCode -eq 127) { $global:TkS.Class = $global:TkE.Dep }
        }
        'fn' {
            $global:TkS.Rc = 0
            $out = (& (Get-TkFn $rest[0]) @($rest | Select-Object -Skip 1)) -join "`n"
        }
        'count' {
            $inner = Invoke-TkProbe $rest
            if ($global:TkS.Rc -eq 0) { $out = [string]@($inner -split "`n" | Where-Object { $_ -ne '' }).Count }
        }
        'px' {
            # px POD COMMAND... : run a command inside a pod (see tk_probe in Bash).
            $out = (Invoke-TkKube $true 0 $false (@('exec', $rest[0], '--') + @($rest | Select-Object -Skip 1))) -join "`n"
            if ($global:TkS.Err -match 'command terminated with exit code') { $global:TkS.Class = $global:TkE.Health }
        }
        'az' {
            # az ARGS... : Azure CLI with the selected subscription; never aborts.
            $out = (Invoke-TkAzTry $rest) -join "`n"
            if ($global:TkS.Rc -ne 0) {
                $e = [string]$global:TkS.Err
                if ($e -cmatch 'az login|AADSTS|not logged in|No subscription found|expired') { $global:TkS.Class = $global:TkE.Auth }
                elseif ($e -cmatch 'AuthorizationFailed|does not have authorization|Forbidden') { $global:TkS.Class = $global:TkE.Perm }
                elseif ($e -cmatch 'ResourceNotFound|ResourceGroupNotFound|was not found|could not be found') { $global:TkS.Class = $global:TkE.NotFound }
                elseif ($global:TkS.Rc -eq 127 -or $e -cmatch 'command not found') { $global:TkS.Class = $global:TkE.Dep }
            }
        }
        'h' {
            # h HELM-ARGS... : Helm with the selected kubeconfig and context
            $out = (Invoke-TkHelmCore $false $rest) -join "`n"
        }
        'witherr' {
            $global:TkS.QuietErr = $true
            try { $inner = Invoke-TkProbe $rest } finally { $global:TkS.QuietErr = $false }
            $out = (@($inner, [string]$global:TkS.Err) | Where-Object { $_ -ne '' }) -join "`n"
        }
        'join' {
            $idx = [Array]::IndexOf($rest, '--')
            if ($idx -lt 0) { Stop-Tk $global:TkE.General "Library error: join needs two probes separated by --." }
            $first = Invoke-TkProbe @($rest[0..($idx - 1)])
            if ($global:TkS.Rc -eq 0) {
                $second = Invoke-TkProbe @($rest[($idx + 1)..($rest.Count - 1)])
                $out = (@($first, $second) | Where-Object { $_ -ne '' }) -join "`n"
            }
        }
        'newer' {
            $dur = $rest[0]
            $inner = Invoke-TkProbe @($rest | Select-Object -Skip 1)
            if ($global:TkS.Rc -eq 0) {
                if ($dur) {
                    $cut = Get-TkCutoffIso $dur
                    $out = (@($inner -split "`n" | Where-Object { $_ -ne '' -and [string]::CompareOrdinal(($_ -split "`t")[0], $cut) -ge 0 })) -join "`n"
                } else { $out = $inner }
            }
        }
        'catalog-count' {
            $inner = Invoke-TkProbe $rest
            if ($global:TkS.Rc -eq 0) {
                $lines = @($inner -split "`n")
                $found = New-Object System.Collections.ArrayList
                foreach ($row in [System.IO.File]::ReadAllLines((Get-TkCatalogFile))) {
                    if ($row -eq '' -or $row.StartsWith('#')) { continue }
                    $c = $row -split "`t"
                    $hits = @($lines | Where-Object { [regex]::IsMatch($_, $c[1], 'IgnoreCase') })
                    if ($hits.Count -eq 0) { continue }
                    $ex = ([string]$hits[0]) -replace "`t", ' '
                    if ($ex.Length -gt 140) { $ex = $ex.Substring(0, 140) }
                    [void]$found.Add("$($c[2])`t$($hits.Count)`t$($c[0])`t$ex")
                }
                $out = $found -join "`n"
            }
        }
        { $_ -in 'last', 'first', 'grep', 'grepv' } {
            # Line filters around another probe (see tk_probe in the Bash library).
            $arg = $rest[0]
            $inner = Invoke-TkProbe @($rest | Select-Object -Skip 1)
            if ($global:TkS.Rc -eq 0) {
                $lines = @()
                if ($inner -ne '') { $lines = @($inner -split "`n") }
                switch ($kind) {
                    'last' { $lines = @($lines | Select-Object -Last ([int]$arg)) }
                    'first' { $lines = @($lines | Select-Object -First ([int]$arg)) }
                    'grep' { $lines = @($lines | Where-Object { [regex]::IsMatch($_, $arg, 'IgnoreCase') }) }
                    'grepv' { $lines = @($lines | Where-Object { -not [regex]::IsMatch($_, $arg, 'IgnoreCase') }) }
                }
                $out = $lines -join "`n"
            }
        }
        default { Stop-Tk $global:TkE.General "Library error: unknown probe type '$kind'." }
    }
    if ($null -eq $out) { $out = '' }
    return [string]$out
}
# Map a Bash-style function name (tk_some_name) to the PowerShell function.
function Get-TkFn([string]$Name) {
    $parts = @($Name -replace '^tk_', '' -split '[_-]' | Where-Object { $_ })
    $pascal = ($parts | ForEach-Object { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) }) -join ''
    $cmd = Get-Command -Name "Invoke-Tk$pascal" -CommandType Function -ErrorAction SilentlyContinue
    if (-not $cmd) { Stop-Tk $global:TkE.General "Library error: unknown function '$Name'." }
    return $cmd
}
# ok TYPE ARGS... : $true when the quiet probe succeeds ("has TOOL" checks PATH).
function Test-TkOk([string[]]$A) {
    if ($A[0] -eq 'has') { return (Test-TkHas $A[1]) }
    [void](Invoke-TkProbe $A)
    return ($global:TkS.Rc -eq 0)
}
# Get-TkValue (TYPE, ARGS...) : stdout of a probe; stops the script on failure.
function Get-TkValue([string[]]$A) {
    $out = Invoke-TkProbe $A
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
    return $out.Trim()
}
function Get-TkValueTry([string[]]$A) {
    $out = Invoke-TkProbe $A
    if ($global:TkS.Rc -ne 0) { return '' }
    return $out.Trim()
}

# --- Lists ---------------------------------------------------------------------------
function Invoke-TkList([string[]]$A) { Invoke-TkListCore $true $A }
function Invoke-TkClist([string[]]$A) { Invoke-TkListCore $false $A }
function Invoke-TkListCore([bool]$Nsd, [string[]]$A) {
    $headers = $A[0]; $tpl = $A[1]; $rest = @($A | Select-Object -Skip 2)
    if ($global:TkOpt['output'] -eq 'native') {
        Invoke-TkKube $Nsd 0 $true (@('get') + $rest + @('-o', 'wide'))
        return
    }
    $tf = New-TkTmpFile 'tpl'
    Set-TkFileText $tf $tpl
    $get = @('get') + $rest + @('-o', "go-template-file=$tf")
    if ($global:TkOpt['watch']) {
        $limit = 300; if ($global:TkOpt['timeout']) { $limit = [int]$global:TkOpt['timeout'] }
        $interval = 5; if ($global:TkOpt['interval']) { $interval = [int]$global:TkOpt['interval'] }
        $start = [DateTime]::UtcNow
        while ($true) {
            $lines = @(Invoke-TkKube $Nsd 0 $true $get)
            try { if (-not [Console]::IsOutputRedirected) { Clear-Host } } catch { }
            Write-Output "Refreshing every ${interval}s - stops after ${limit}s or Ctrl+C - $(Get-TkNowIso)"
            Write-Output ''
            Format-TkRows $headers $lines
            if (([DateTime]::UtcNow - $start).TotalSeconds -ge $limit) { break }
            Start-Sleep -Seconds $interval
        }
        Write-TkErr 'Watch finished (time limit reached). Use --timeout to watch longer.'
        return
    }
    $lines = @(Invoke-TkKube $Nsd 0 $true $get)
    $lines = @(Select-TkSince $headers $lines)
    Format-TkRows $headers $lines
}
# Select-TkSince HEADERS LINES : when the script has a --since option and the
# first column is a time (":age"), keep only the rows newer than that.
function Select-TkSince([string]$Headers, [string[]]$Lines) {
    if (-not $global:TkOpt['since']) { return $Lines }
    if (-not (($Headers -split ',')[0]).EndsWith(':age')) { return $Lines }
    $cut = Get-TkCutoffIso ([string]$global:TkOpt['since'])
    return @($Lines | Where-Object { [string]::CompareOrdinal(($_ -split "`t")[0], $cut) -ge 0 })
}

# --- Change operations -----------------------------------------------------------------
function Test-TkProtectedContext {
    $pats = Get-TkCfg 'PROTECTED_CONTEXTS'
    if (-not $pats) { return $false }
    $ctx = Get-TkContextName
    foreach ($p in $pats.Split(',')) { if ($p -and ($ctx -clike $p)) { return $true } }
    return $false
}
# Write-TkBanner ACTION NSD DESTRUCTIVE : show what is about to change, and where.
function Write-TkBanner([string]$Action, [bool]$Nsd = $true, [bool]$Destructive = $false) {
    $title = 'CHANGE OPERATION'; if ($Destructive) { $title = 'DESTRUCTIVE OPERATION' }
    $mode = 'LIVE'; if ($global:TkOpt['dry-run']) { $mode = 'DRY RUN (nothing will be changed)' }
    Write-TkErr '------------------------------------------------------------'
    Write-TkErr $title
    Write-TkErr "  Action    : $Action"
    Write-TkErr "  Context   : $(Get-TkContextName)"
    Write-TkErr "  Cluster   : $(Get-TkServerUrl)"
    if ($Nsd) { Write-TkErr "  Namespace : $(Get-TkNsLabel)" }
    Write-TkErr "  Mode      : $mode"
    Write-TkErr '------------------------------------------------------------'
    if (Test-TkProtectedContext) { Invoke-TkConfirm @("Context '$(Get-TkContextName)' is listed in PROTECTED_CONTEXTS.") }
}
function Invoke-TkBanner([string[]]$A) {
    $nsd = $true; if ($A.Count -gt 1 -and $A[1] -eq '0') { $nsd = $false }
    $d = $false; if ($A.Count -gt 2 -and $A[2] -eq '1') { $d = $true }
    Write-TkBanner $A[0] $nsd $d
}
function Invoke-TkGuardNamespace([string[]]$A) {
    $list = (Get-TkCfg 'PROTECTED_NAMESPACES' 'default,kube-system,kube-public,kube-node-lease').Split(',')
    if ($list -ccontains $A[0]) {
        Stop-Tk $global:TkE.Unsupported "Namespace '$($A[0])' is protected (PROTECTED_NAMESPACES). This toolkit will not delete it."
    }
}
function Invoke-TkMutateCore([bool]$Nsd, [bool]$Destructive, [string]$DryMode, [string[]]$A) {
    $desc = $A[0]; $rest = @($A | Select-Object -Skip 1)
    Write-TkBanner $desc $Nsd $Destructive
    if ($Destructive) { Invoke-TkConfirm @("About to: $desc.") }
    if ($global:TkOpt['dry-run']) {
        if ($DryMode -eq 'server') {
            Invoke-TkKube $Nsd 0 $true ($rest + @('--dry-run=server'))
            Write-TkErr 'DRY RUN: the API server checked the request. Nothing was changed.'
        } else {
            Write-TkErr 'PREVIEW ONLY: this operation has no server-side dry run. Nothing was executed.'
            Write-TkErr ('  Would run: kubectl ' + ((Get-TkKubeArgs $Nsd 1 $rest) -join ' '))
        }
        return
    }
    Invoke-TkKube $Nsd 2 $true $rest
    Write-TkErr "Done: $desc"
}
function Invoke-TkMutate([string[]]$A) { Invoke-TkMutateCore $true $false 'server' $A }
function Invoke-TkCmutate([string[]]$A) { Invoke-TkMutateCore $false $false 'server' $A }
function Invoke-TkDestroy([string[]]$A) { Invoke-TkMutateCore $true $true 'server' $A }
function Invoke-TkCdestroy([string[]]$A) { Invoke-TkMutateCore $false $true 'server' $A }
function Invoke-TkMutatePreview([string[]]$A) { Invoke-TkMutateCore $true $false 'preview' $A }
function Invoke-TkCmutatePreview([string[]]$A) { Invoke-TkMutateCore $false $false 'preview' $A }
function Invoke-TkDestroyPreview([string[]]$A) { Invoke-TkMutateCore $true $true 'preview' $A }
function Invoke-TkCdestroyPreview([string[]]$A) { Invoke-TkMutateCore $false $true 'preview' $A }

# --- Templates ---------------------------------------------------------------------------
# Get-TkVal KEY : value used by %{KEY} placeholders and ${KEY} in task steps.
function Get-TkVal([string]$Key) {
    switch -Regex ($Key) {
        '^NS$' { return (Get-TkEffectiveNamespace) }
        '^CTX$' { return (Get-TkContextName) }
        '^ROOT$' { return $global:TkRoot }
        '^SERVER$' { return (Get-TkServerUrl) }
        '^TMP$' { return (Get-TkTmpDir) }
        '^NOW$' { return (Get-TkNowIso) }
        '^DEVNULL$' { if ((Get-TkOs) -eq 'windows') { return 'NUL' } else { return '/dev/null' } }
        '^PROFILE$' { if ($global:TkS.ProfileName) { return $global:TkS.ProfileName } else { return '(none - defaults only)' } }
        '^STAMP$' { return (Get-TkStamp) }
        '^STAMPLOWER$' { return (Get-TkStamp).ToLowerInvariant() }
        '^DOMAIN$' { return (Get-TkCfg 'CLUSTER_DNS_DOMAIN') }
        '^OUT$' { return ($global:TkRoot + '/output') }
        '^CFG\.' { return (Get-TkCfg $Key.Substring(4)) }
        '^VER\.[^.]+\..+' { $k = $Key.Substring(4); $dot = $k.IndexOf('.'); return (Get-TkVer $k.Substring(0, $dot) $k.Substring($dot + 1)) }
    }
    $v = $global:TkOpt[$Key]
    if ($null -eq $v) { return '' }
    if ($v -is [bool]) { if ($v) { return 'true' } else { return '' } }
    return [string]$v
}
function ConvertTo-TkFiltered([string]$Value, [string]$Filter) {
    switch ($Filter) {
        '' { return $Value }
        'raw' { return $Value }
        'q' { return (ConvertTo-TkJsonString $Value) }
        'int' { if ($Value -cnotmatch '^[0-9]+$') { Stop-Tk $global:TkE.Args "Expected a number but got '$Value'." }; return $Value }
        'lower' { return $Value.ToLowerInvariant() }
        'b64' { return [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Value)) }
        default { Stop-Tk $global:TkE.General "Library error: unknown template filter '$Filter'." }
    }
}
function Expand-TkLine([string]$Line, [hashtable]$Item) {
    $sb = New-Object System.Text.StringBuilder
    $rest = $Line
    while ($true) {
        $start = $rest.IndexOf('%{')
        if ($start -lt 0) { break }
        $end = $rest.IndexOf('}', $start)
        if ($end -lt 0) { break }
        [void]$sb.Append($rest.Substring(0, $start))
        $expr = $rest.Substring($start + 2, $end - $start - 2)
        $rest = $rest.Substring($end + 1)
        $key = $expr; $filter = ''
        $bar = $expr.IndexOf('|')
        if ($bar -ge 0) { $key = $expr.Substring(0, $bar); $filter = $expr.Substring($bar + 1) }
        if ($Item -and $Item.ContainsKey($key)) { $val = [string]$Item[$key] } else { $val = Get-TkVal $key }
        [void]$sb.Append((ConvertTo-TkFiltered $val $filter))
    }
    [void]$sb.Append($rest)
    return $sb.ToString()
}
# Test-TkCond EXPR : evaluate "a|b,!c" - comma means AND, bar means OR, ! negates.
function Test-TkCond([string]$Expr) {
    foreach ($term in $Expr.Split(',')) {
        $any = $false
        foreach ($atom in $term.Split('|')) {
            $neg = $false
            if ($atom.StartsWith('!')) { $neg = $true; $atom = $atom.Substring(1) }
            $v = Get-TkVal $atom
            if ($neg) { if (-not $v) { $any = $true } } else { if ($v) { $any = $true } }
        }
        if (-not $any) { return $false }
    }
    return $true
}
# Expand-TkTemplate TEMPLATE : fill in placeholders (see lib/bash/tk-kube.sh,
# tk_render, for the template syntax). Returns an array of lines.
function Expand-TkTemplate([string]$Template) {
    $out = New-Object System.Collections.ArrayList
    foreach ($raw in ($Template -split "`r?`n")) {
        $line = $raw
        if ($line -cmatch '^(.*\S)?\s*#\?([!A-Za-z0-9_.,|-]+)\s*$') {
            $line = [string]$Matches[1]
            if (-not (Test-TkCond $Matches[2])) { continue }
        }
        if ($line -cmatch '^(.*\S)?\s*#\*([A-Za-z0-9_-]+)\s*$') {
            $line = [string]$Matches[1]
            foreach ($item in (Get-TkItems (Get-TkVal $Matches[2]))) {
                $eq = $item.IndexOf('=')
                $k = $item; $v = $item
                if ($eq -ge 0) { $k = $item.Substring(0, $eq); $v = $item.Substring($eq + 1) }
                [void]$out.Add((Expand-TkLine $line @{ item = $item; k = $k; v = $v }))
            }
            continue
        }
        [void]$out.Add((Expand-TkLine $line $null))
    }
    return ,$out.ToArray()
}
function Get-TkManifestKinds([string[]]$Lines) {
    return @($Lines | Where-Object { $_ -cmatch '^kind:\s*(\S+)' } | ForEach-Object { ($_ -replace '^kind:\s*', '').Trim() })
}
function Invoke-TkApply([string[]]$A) { Invoke-TkApplyCore $true $A[0] }
function Invoke-TkCapply([string[]]$A) { Invoke-TkApplyCore $false $A[0] }
function Invoke-TkApplyCore([bool]$Nsd, [string]$Template) {
    $lines = Expand-TkTemplate $Template
    $mf = (New-TkTmpFile 'manifest') + '.yaml'
    Set-TkFileText $mf (($lines -join "`n") + "`n")
    $kinds = Get-TkManifestKinds $lines
    Write-TkBanner "Apply manifest ($($kinds.Count) resource(s): $($kinds -join ', '))" $Nsd $false
    if ($global:TkOpt['dry-run']) {
        Write-Output $lines
        $res = @(Invoke-TkKube $Nsd 0 $true @('apply', '-f', $mf, '--field-manager=k8s-platform-toolkit', '--dry-run=server'))
        foreach ($l in $res) { Write-TkErr $l }
        Write-TkErr 'DRY RUN: the API server checked the manifest. Nothing was changed.'
        return
    }
    if ($global:TkOpt['debug']) { foreach ($l in $lines) { Write-TkErr $l } }
    Invoke-TkKube $Nsd 2 $true @('apply', '-f', $mf, '--field-manager=k8s-platform-toolkit')
}
function Invoke-TkDeleteRendered([string[]]$A) { Invoke-TkDeleteRenderedCore $true $A[0] }
function Invoke-TkCdeleteRendered([string[]]$A) { Invoke-TkDeleteRenderedCore $false $A[0] }
function Invoke-TkDeleteRenderedCore([bool]$Nsd, [string]$Template) {
    $lines = Expand-TkTemplate $Template
    $mf = (New-TkTmpFile 'manifest') + '.yaml'
    Set-TkFileText $mf (($lines -join "`n") + "`n")
    Invoke-TkMutateCore $Nsd $true 'server' @("Delete $((Get-TkManifestKinds $lines) -join ', ')", 'delete', '-f', $mf, '--ignore-not-found')
}
function Invoke-TkRenderTo([string[]]$A) { Set-TkFileText $A[0] (((Expand-TkTemplate $A[1]) -join "`n") + "`n") }

# --- Create-or-update ------------------------------------------------------------------------
# ensure DESCRIPTION KUBECTL-CREATE-ARGS... : "kubectl create --dry-run=client -o yaml"
# followed by "kubectl apply", so that running the script twice is safe. The
# manifest can hold Secret data: it is kept in a private temporary file.
function Invoke-TkEnsure([string[]]$A) { Invoke-TkEnsureCore $true $A }
function Invoke-TkCensure([string[]]$A) { Invoke-TkEnsureCore $false $A }
# A namespace that exists already is left exactly as it is: applying a bare
# namespace over it would take away labels that create-namespace (or a person)
# put there on purpose, such as the sidecar-injection or Pod Security labels.
function Invoke-TkEnsureCore([bool]$Nsd, [string[]]$A) {
    $desc = $A[0]; $rest = @($A | Select-Object -Skip 1)
    if ($rest.Count -ge 2 -and $rest[0] -ceq 'namespace' -and $rest[1] -and (Test-TkOk @('k', 'get', 'namespace', [string]$rest[1], '-o', 'name'))) {
        Write-TkBanner $desc $Nsd $false
        Write-TkErr "Namespace $($rest[1]) exists already. It was left as it is (its labels and annotations are not touched)."
        return
    }
    $lines = @(Invoke-TkKube $Nsd 0 $true (@('create') + $rest + @('--dry-run=client', '-o', 'yaml')))
    $mf = (New-TkTmpFile 'ensure') + '.yaml'
    Set-TkFileText $mf (($lines -join "`n") + "`n")
    Write-TkBanner $desc $Nsd $false
    try {
        if ($global:TkOpt['dry-run']) {
            Invoke-TkKube $Nsd 0 $true @('apply', '-f', $mf, '--field-manager=k8s-platform-toolkit', '--dry-run=server')
            Write-TkErr 'DRY RUN: the API server checked the request. Nothing was changed.'
        } else {
            Invoke-TkKube $Nsd 2 $true @('apply', '-f', $mf, '--field-manager=k8s-platform-toolkit')
            Write-TkErr "Done: $desc"
        }
    } finally { Remove-Item -LiteralPath $mf -Force -ErrorAction SilentlyContinue }
}

# --- Waiting -------------------------------------------------------------------------------
function Invoke-TkWaitCore([bool]$Nsd, [string[]]$A) {
    $secs = 300; if ($global:TkOpt['timeout']) { $secs = [int]$global:TkOpt['timeout'] }
    Invoke-TkKube $Nsd 2 $false ($A + @("--timeout=${secs}s"))
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        if ($global:TkS.Err -cmatch 'timed out|exceeded its progress deadline') {
            Write-TkErr "HINT: still not ready after ${secs}s. Use the diagnose-* scripts to find out why."
            exit $global:TkE.Timeout
        }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
}
function Invoke-TkWait([string[]]$A) { Invoke-TkWaitCore $true (@('wait') + $A) }
function Invoke-TkCwait([string[]]$A) { Invoke-TkWaitCore $false (@('wait') + $A) }
function Invoke-TkRolloutWait([string[]]$A) { Invoke-TkWaitCore $true (@('rollout', 'status') + $A) }

# --- Inventory of what the toolkit created ---------------------------------------------------
function Get-TkInventoryFile {
    $ctx = (Get-TkContextName) -replace '[^A-Za-z0-9._-]', '_'
    return [IO.Path]::Combine($global:TkRoot, 'output', 'inventory', "$ctx.tsv")
}
function Invoke-TkInventoryAdd([string[]]$A) {
    if ($global:TkOpt['dry-run']) { return }
    $f = Get-TkInventoryFile
    try {
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $f))
        $demo = 'manual'; if ($env:TK_DEMO) { $demo = $env:TK_DEMO }
        [IO.File]::AppendAllText($f, ((Get-TkNowIso), $demo, $A[0], $A[1], $A[2] -join "`t") + "`n")
    } catch { Write-TkDebug "Inventory not updated: $($_.Exception.Message)" }
}
