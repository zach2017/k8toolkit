# =============================================================================
# Tk.Tools.ps1 - wrappers for Helm, Azure CLI, istioctl, and for calling other
# toolkit scripts (orchestration with resume support).
# =============================================================================

# --- Helm ----------------------------------------------------------------------------
function Get-TkHelmMajor {
    if (-not $global:TkS.HelmMajor) {
        $m = '3'
        $r = Invoke-TkNative 'helm' @('version', '--template', '{{.Version}}')
        if ($r.ExitCode -eq 0 -and $r.StdOut -cmatch '^v?([0-9]+)\.') { $m = $Matches[1] }
        $global:TkS.HelmMajor = $m
    }
    return [int]$global:TkS.HelmMajor
}
function Get-TkHelmArgs([string[]]$A) {
    $out = @()
    if ($global:TkOpt['kubeconfig']) { $out += "--kubeconfig=$($global:TkOpt['kubeconfig'])" }
    if ($global:TkOpt['context']) { $out += "--kube-context=$($global:TkOpt['context'])" }
    return @($out + $A)
}
function Invoke-TkHelmCore([bool]$Abort, [string[]]$A) {
    $r = Invoke-TkNative 'helm' (Get-TkHelmArgs $A)
    $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.ExitCode -ne 0) {
        $cls = Get-TkKubeClass $r.StdErr
        if ($cls -eq $global:TkE.General) { $cls = $global:TkE.Helm }
        if ($r.StdErr -cmatch 'release: not found|not found') { $cls = $global:TkE.NotFound }
        if ($r.ExitCode -eq 127) { $cls = $global:TkE.Dep }
        $global:TkS.Class = $cls
        if ($Abort) {
            if ($r.StdErr) { Write-TkErr $r.StdErr }
            if ($cls -eq $global:TkE.Helm) { Write-TkErr 'HINT: Helm reported a failure. Run check-helm-errors and get-helm-release-history.' }
            else { Write-TkKubeHint $cls }
            exit $cls
        }
        return
    }
    if ($r.StdErr) { Write-TkErr $r.StdErr }
}
function Invoke-TkHelmMajor([string[]]$A) { return [string](Get-TkHelmMajor) }
function Invoke-TkHelm([string[]]$A) { Invoke-TkHelmCore $true $A }
function Invoke-TkHelmTry([string[]]$A) { Invoke-TkHelmCore $false $A }
function Test-TkHelmOk([string[]]$A) { [void](Invoke-TkHelmCore $false $A); return ($global:TkS.Rc -eq 0) }

# Get-TkChartSource COMPONENT : chart reference for "helm install". Honours the
# air-gapped settings AIRGAP_CHART_DIR, INTERNAL_HELM_OCI, INTERNAL_HELM_REPO_URL.
function Get-TkChartSource([string]$Comp) {
    $chart = Get-TkVer $Comp 'chart'
    # The toolkit's own charts (no repository in versions.yaml) are installed
    # straight from the helm/ folder - in every network, also an air-gapped one.
    $ownUrl = Get-TkYaml2 ([IO.Path]::Combine((Get-TkConfigDir), 'versions.yaml')) $Comp 'repo_url'
    $ownChart = [IO.Path]::Combine($global:TkRoot, 'helm', $chart)
    if ((-not $ownUrl) -and (Test-Path -LiteralPath ([IO.Path]::Combine($ownChart, 'Chart.yaml')) -PathType Leaf)) { return $ownChart }
    $version = [string]$global:TkOpt['chart-version']; if (-not $version) { $version = Get-TkVer $Comp 'chart_version' }
    $dir = Get-TkCfg 'AIRGAP_CHART_DIR'; $oci = Get-TkCfg 'INTERNAL_HELM_OCI'; $mirror = Get-TkCfg 'INTERNAL_HELM_REPO_URL'
    if ($dir) {
        $tgz = [IO.Path]::Combine($dir, "$chart-$version.tgz")
        if (-not (Test-Path -LiteralPath $tgz -PathType Leaf)) { Stop-Tk $global:TkE.NotFound "Offline chart not found: $tgz (run download-required-charts on a connected machine)." }
        return $tgz
    }
    if ($oci) { return ($oci.TrimEnd('/') + '/' + $chart) }
    $repoName = Get-TkVer $Comp 'repo_name'; $repoUrl = Get-TkVer $Comp 'repo_url'
    if ($mirror) { $repoUrl = $mirror }
    if ($repoUrl.StartsWith('oci://')) { return ($repoUrl.TrimEnd('/') + '/' + $chart) }
    $known = $false
    if ($global:TkOpt['dry-run']) {
        $l = Invoke-TkNative 'helm' @('repo', 'list')
        if ($l.ExitCode -eq 0) { foreach ($line in ($l.StdOut -split "`n")) { if (($line -split '\s+')[0] -ceq $repoName) { $known = $true } } }
    }
    if (-not $known) {
        $r = Invoke-TkNative 'helm' @('repo', 'add', $repoName, $repoUrl, '--force-update')
        if ($r.ExitCode -ne 0) { Stop-Tk $global:TkE.Network "Cannot add Helm repository $repoUrl. In restricted networks set INTERNAL_HELM_REPO_URL, INTERNAL_HELM_OCI or AIRGAP_CHART_DIR (see docs/35-Air-Gapped-Installation.md)." }
        $u = Invoke-TkNative 'helm' @('repo', 'update', $repoName)
        if ($u.ExitCode -ne 0) { Write-TkLog 'WARN' "Could not refresh Helm repository $repoName; using the cached index." }
    }
    return "$repoName/$chart"
}
# helm-install RELEASE CHART-REF NAMESPACE VERSION [EXTRA HELM ARGS...]
function Invoke-TkHelmInstall([string[]]$A) {
    $release = $A[0]; $chart = $A[1]; $ns = $A[2]; $version = $A[3]; $extra = @($A | Select-Object -Skip 4)
    $h = @('upgrade', '--install', $release, $chart, "--namespace=$ns", '--create-namespace')
    if ($version) { $h += "--version=$version" }
    foreach ($f in (Get-TkItems $global:TkOpt['values'])) { $h += "--values=$f" }
    $secs = 300; if ($global:TkOpt['timeout']) { $secs = [int]$global:TkOpt['timeout'] }
    if (-not $global:TkOpt['no-wait']) { $h += @('--wait', "--timeout=${secs}s") }
    if ($global:TkOpt['rollback-on-failure']) { if ((Get-TkHelmMajor) -ge 4) { $h += '--rollback-on-failure' } else { $h += '--atomic' } }
    if ($global:TkOpt['dry-run']) { $h += '--dry-run=server' }
    $h += $extra
    $saved = $global:TkOpt['namespace']; $global:TkOpt['namespace'] = $ns
    $v = ''; if ($version) { $v = " $version" }
    Write-TkBanner "Install or upgrade Helm release '$release' (chart $chart$v)" $true $false
    $global:TkOpt['namespace'] = $saved
    $r = Invoke-TkNative 'helm' (Get-TkHelmArgs $h)
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.StdErr) { Write-TkErr $r.StdErr }
    if ($r.ExitCode -ne 0) {
        $cls = Get-TkKubeClass $r.StdErr
        if ($r.StdErr -cmatch 'timed out|context deadline exceeded') { $cls = $global:TkE.Timeout }
        if ($r.StdErr -cmatch 'cluster unreachable') { $cls = $global:TkE.Cluster }
        if ($r.StdErr -cmatch 'invalid ownership metadata|cannot be imported into the current release|exists and cannot be imported') { $cls = $global:TkE.Conflict }
        if ($cls -eq $global:TkE.General) { $cls = $global:TkE.Helm }
        if ($r.ExitCode -eq 127) { $cls = $global:TkE.Dep }
        Write-TkErr "HINT: the release may be in a failed state. Run get-helm-release-status --release $release --namespace $ns, then check-helm-errors."
        exit $cls
    }
    if ($global:TkOpt['dry-run']) { Write-TkErr 'DRY RUN: Helm rendered the chart and the API server checked it. Nothing was changed.' }
    else {
        Invoke-TkInventoryAdd @('helm-release', $ns, $release)
        Write-TkErr "Done: release '$release' is deployed in namespace '$ns'."
    }
}
# helm-component COMPONENT [EXTRA HELM ARGS...] : install a pinned component
# described in config\versions.yaml.
function Invoke-TkHelmComponent([string[]]$A) {
    $comp = $A[0]; $extra = @($A | Select-Object -Skip 1)
    $release = [string]$global:TkOpt['release']; if (-not $release) { $release = Get-TkVer $comp 'release' }
    $ns = [string]$global:TkOpt['namespace']
    if (-not $ns -or -not (Test-TkWasSet 'namespace')) {
        $nsKey = Get-TkVerOptional $comp 'namespace_key'
        if ($nsKey) { $ns = Get-TkCfg $nsKey (Get-TkVer $comp 'namespace') } else { $ns = Get-TkVer $comp 'namespace' }
    }
    $chart = Get-TkChartSource $comp
    $version = [string]$global:TkOpt['chart-version']; if (-not $version) { $version = Get-TkVer $comp 'chart_version' }
    $pre = @(); $post = @()
    $values = [IO.Path]::Combine($global:TkRoot, 'config', 'values', "$comp.yaml")
    if (Test-Path -LiteralPath $values -PathType Leaf) { $pre += "--values=$values" }
    $values = [IO.Path]::Combine($global:TkRoot, 'config', 'values', "$comp.$(Get-TkCfg 'PLATFORM' 'generic').yaml")
    if (Test-Path -LiteralPath $values -PathType Leaf) { $post += "--values=$values" }
    Invoke-TkHelmInstall (@($release, $chart, $ns, $version) + $pre + $extra + $post)
}
# helm-uninstall RELEASE NAMESPACE : remove a release after confirmation.
function Invoke-TkHelmUninstall([string[]]$A) {
    $release = $A[0]; $ns = $A[1]
    $saved = $global:TkOpt['namespace']; $global:TkOpt['namespace'] = $ns
    Write-TkBanner "Uninstall Helm release '$release'" $true $true
    $global:TkOpt['namespace'] = $saved
    if (-not (Test-TkHelmOk @('status', $release, "--namespace=$ns"))) {
        Write-TkErr "Release '$release' is not installed in namespace '$ns'. Nothing to do."
        return
    }
    Invoke-TkConfirm @("About to uninstall Helm release '$release' from namespace '$ns'.")
    if ($global:TkOpt['dry-run']) {
        Invoke-TkHelm @('uninstall', $release, "--namespace=$ns", '--dry-run')
        Write-TkErr 'DRY RUN: nothing was removed.'
        return
    }
    $secs = 300; if ($global:TkOpt['timeout']) { $secs = [int]$global:TkOpt['timeout'] }
    Invoke-TkHelm @('uninstall', $release, "--namespace=$ns", '--wait', "--timeout=${secs}s")
    Write-TkErr "Done: release '$release' was removed. CRDs and PersistentVolumeClaims are kept unless you remove them yourself."
}

# helm-repo-add NAME URL : add (or refresh) a chart repository. A password is
# read from --password-file or a hidden prompt and handed to Helm on standard
# input, never on the command line.
function Invoke-TkHelmRepoAdd([string[]]$A) {
    $name = $A[0]; $url = $A[1]
    if ($url -like 'oci://*') { Stop-Tk $global:TkE.Args 'OCI registries are not added as repositories. Use the oci:// address directly as the chart, and sign in with: helm registry login' }
    if ($url -like 'http://*') { Invoke-TkWarn @('The repository address uses plain http: charts and credentials travel unencrypted.') }
    $user = [string]$global:TkOpt['username']
    if ($user) {
        $pw = Get-TkSecretValue ([string]$global:TkOpt['password-file']) "Password for $user at $url"
        $r = Invoke-TkNative 'helm' @('repo', 'add', $name, $url, '--force-update', '--username', $user, '--password-stdin') $pw
        $pw = $null
    } else {
        $r = Invoke-TkNative 'helm' @('repo', 'add', $name, $url, '--force-update')
    }
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.ExitCode -ne 0) {
        if ($r.StdErr) { Write-TkErr $r.StdErr }
        Write-TkErr 'HINT: check the address and your network. In restricted networks use an internal mirror (INTERNAL_HELM_REPO_URL) or offline charts (AIRGAP_CHART_DIR).'
        exit $global:TkE.Network
    }
}

# kdiff FILE : show what "kubectl apply -f FILE" would change (server-side diff).
function Invoke-TkKdiff([string[]]$A) {
    $full = Get-TkKubeArgs $true 2 @('diff', '-f', $A[0])
    $r = Invoke-TkNative 'kubectl' $full
    $global:TkS.Rc = $r.ExitCode
    switch ($r.ExitCode) {
        0 { Write-Output 'No differences: the cluster already matches.' }
        1 {
            if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
            Write-TkErr ''
            Write-TkErr 'Differences found (lines starting with - are removed, + are added). Nothing was changed.'
        }
        default {
            if ($r.StdErr) { Write-TkErr $r.StdErr }
            $cls = Get-TkKubeClass $r.StdErr
            Write-TkKubeHint $cls
            exit $cls
        }
    }
}

# --- Azure CLI -------------------------------------------------------------------------
function Invoke-TkAz([string[]]$A) {
    $full = @($A)
    if ($global:TkOpt['subscription']) { $full += @('--subscription', [string]$global:TkOpt['subscription']) }
    $fmt = 'table'
    switch ([string]$global:TkOpt['output']) { 'json' { $fmt = 'json' } 'yaml' { $fmt = 'yaml' } 'csv' { $fmt = 'tsv' } 'none' { $fmt = 'none' } }
    if (($full -cnotcontains '-o') -and ($full -cnotcontains '--output')) { $full += @('--output', $fmt) }
    $full += '--only-show-errors'
    $r = Invoke-TkNative 'az' $full
    $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.ExitCode -ne 0) {
        if ($r.StdErr) { Write-TkErr $r.StdErr }
        if ($r.ExitCode -eq 127) { exit $global:TkE.Dep }
        if ($r.StdErr -cmatch 'az login|AADSTS|not logged in|No subscription found|expired') { Write-TkErr 'HINT: sign in first with azure-login.'; exit $global:TkE.Auth }
        if ($r.StdErr -cmatch 'AuthorizationFailed|does not have authorization|Forbidden') { Write-TkErr 'HINT: your Azure account lacks the required role. Ask for Reader on the resource group at minimum.'; exit $global:TkE.Perm }
        if ($r.StdErr -cmatch 'ResourceNotFound|ResourceGroupNotFound|was not found|could not be found') { exit $global:TkE.NotFound }
        if ($r.StdErr -cmatch 'Failed to resolve|Max retries exceeded|Connection aborted|timed out') { exit $global:TkE.Network }
        exit $global:TkE.General
    }
}
function Invoke-TkAzTry([string[]]$A) {
    $full = @($A)
    if ($global:TkOpt['subscription']) { $full += @('--subscription', [string]$global:TkOpt['subscription']) }
    $full += '--only-show-errors'
    $r = Invoke-TkNative 'az' $full
    $global:TkS.Rc = $r.ExitCode; $global:TkS.Err = $r.StdErr
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
}

# --- istioctl --------------------------------------------------------------------------
function Invoke-TkIstioctl([string[]]$A) {
    $full = @()
    if ($global:TkOpt['kubeconfig']) { $full += "--kubeconfig=$($global:TkOpt['kubeconfig'])" }
    if ($global:TkOpt['context']) { $full += "--context=$($global:TkOpt['context'])" }
    $full += "--istioNamespace=$(Get-TkCfg 'ISTIO_NAMESPACE' 'istio-system')"
    $full += $A
    $r = Invoke-TkNative 'istioctl' $full
    if ($r.StdOut -ne '') { Write-Output ($r.StdOut -split "`n") }
    if ($r.StdErr) { Write-TkErr $r.StdErr }
    if ($r.ExitCode -eq 127) { exit $global:TkE.Dep }
    if ($r.ExitCode -ne 0) { Stop-Tk $global:TkE.General "istioctl failed (exit $($r.ExitCode))." }
}

# --- Calling other toolkit scripts ---------------------------------------------------------
function Get-TkScriptPath([string]$Name) {
    $map = [IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv')
    if (Test-Path -LiteralPath $map -PathType Leaf) {
        foreach ($line in [IO.File]::ReadAllLines($map)) {
            $c = $line.Split("`t")
            if ($c.Count -ge 2 -and $c[0] -ceq $Name) { return [IO.Path]::Combine($global:TkRoot, $c[1].Replace('/', [IO.Path]::DirectorySeparatorChar), "$Name.ps1") }
        }
    }
    Stop-Tk $global:TkE.General "Unknown toolkit script: $Name"
}
function Set-TkCallEnv {
    if ($global:TkS.ProfileName) { $env:TK_PROFILE = $global:TkS.ProfileName }
    if ($global:TkOpt['context']) { $env:KUBE_CONTEXT = [string]$global:TkOpt['context'] }
    if ($global:TkOpt['kubeconfig']) { $env:KUBECONFIG = [string]$global:TkOpt['kubeconfig'] }
    if ($global:TkOpt['yes']) { $env:TK_ASSUME_YES = '1' }
    if ($global:TkOpt['dry-run']) { $env:TK_DRY_RUN = '1' }
    if ($global:TkOpt['non-interactive']) { $env:TK_NON_INTERACTIVE = '1' }
    if ($global:TkOpt['debug']) { $env:TK_DEBUG = '1' }
    if ($global:TkOpt['no-color']) { $env:NO_COLOR = '1' }
}
function Get-TkHostExe {
    try { $p = (Get-Process -Id $PID).Path; if ($p) { return $p } } catch { }
    if (Test-TkHas 'pwsh') { return 'pwsh' }
    return 'powershell'
}
# Each script runs in its own PowerShell process so that settings never leak
# from one task into the next.
function Invoke-TkScript([string]$Name, [string[]]$Rest) {
    $path = Get-TkScriptPath $Name
    Set-TkCallEnv
    Write-TkDebug ("call: $Name " + ($Rest -join ' '))
    $exe = Get-TkHostExe
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    try { & $exe -NoLogo -NoProfile -File $path @Rest } finally { $ErrorActionPreference = $old }
    $global:TkS.Rc = $LASTEXITCODE
    if ($null -eq $global:TkS.Rc) { $global:TkS.Rc = 0 }
}
# call NAME ARGS... : run another script; stop when it fails.
function Invoke-TkCall([string[]]$A) {
    Invoke-TkScript $A[0] @($A | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkS.Rc "Step failed: $($A[0]) (exit $($global:TkS.Rc))." }
}
# trycall NAME ARGS... : run another script; exit code stays in $TkS.Rc.
function Invoke-TkTrycall([string[]]$A) { Invoke-TkScript $A[0] @($A | Select-Object -Skip 1) }

# --- Orchestration with resume ---------------------------------------------------------------
function Invoke-TkStepsBegin([string[]]$A) {
    $ctx = (Get-TkContextName) -replace '[^A-Za-z0-9._-]', '_'
    $dir = [IO.Path]::Combine($global:TkRoot, 'output', 'state')
    [void][IO.Directory]::CreateDirectory($dir)
    $s = $global:TkS.Steps
    $s.State = [IO.Path]::Combine($dir, "$($A[0]).$ctx.state")
    $env:TK_DEMO = $A[0]
    if (-not $global:TkOpt['resume'] -and -not $global:TkOpt['dry-run']) { [IO.File]::WriteAllText($s.State, '') }
    if (-not $global:TkOpt['start-at']) { $s.Started = $true }
    Write-TkErr "Target context: $(Get-TkContextName)   Cluster: $(Get-TkServerUrl)"
}
# step ID TITLE SCRIPT ARGS... : run one step unless it is skipped.
function Invoke-TkStep([string[]]$A) {
    $id = $A[0]; $title = $A[1]; $call = @($A | Select-Object -Skip 2)
    $s = $global:TkS.Steps
    if (-not $s.Started) {
        if ($id -ceq [string]$global:TkOpt['start-at']) { $s.Started = $true }
        else { Write-TkErr "[step $id] skipped (before --start-at $($global:TkOpt['start-at'])): $title"; $s.Skipped++; return }
    }
    if ($s.Stopped) { Write-TkErr "[step $id] skipped (after --stop-after $($global:TkOpt['stop-after'])): $title"; $s.Skipped++; return }
    if (([string]$global:TkOpt['skip']).Split(',') -ccontains $id) { Write-TkErr "[step $id] skipped (--skip): $title"; $s.Skipped++; return }
    if ($global:TkOpt['resume'] -and (Test-Path -LiteralPath $s.State -PathType Leaf) -and (@([IO.File]::ReadAllLines($s.State)) -ccontains $id)) {
        Write-TkErr "[step $id] already done (--resume): $title"; $s.Skipped++; return
    }
    Write-TkErr ''
    Write-TkErr "[step $id] $title"
    Invoke-TkScript $call[0] @($call | Select-Object -Skip 1)
    if ($global:TkS.Rc -ne 0) {
        Write-TkLog 'ERROR' "Step $id failed: $($call[0]) (exit $($global:TkS.Rc))."
        Write-TkErr "Fix the problem, then continue with: --resume   (or --start-at $id)"
        Write-TkErr "Steps completed before the failure are recorded in $($s.State)"
        exit $global:TkE.Partial
    }
    if (-not $global:TkOpt['dry-run']) { [IO.File]::AppendAllText($s.State, "$id`n") }
    $s.Done++
    if ($id -ceq [string]$global:TkOpt['stop-after']) { $s.Stopped = $true }
}
function Invoke-TkStepsEnd([string[]]$A) {
    $s = $global:TkS.Steps
    if (-not $s.Started) { Stop-Tk $global:TkE.Args "--start-at $($global:TkOpt['start-at']) does not match any step id." }
    Write-TkErr ''
    Write-TkErr "Finished: $($s.Done) step(s) run, $($s.Skipped) skipped."
}
