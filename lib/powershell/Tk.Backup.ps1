# =============================================================================
# Tk.Backup.ps1 - backup and restore of Kubernetes objects (PowerShell).
#
# The same engine as lib/bash/tk-backup.sh; see that file for the layout of a
# backup folder and the rules (no secret values unless asked, then encrypted;
# no plain-text secrets on disk; generated fields removed; conflicts checked
# before a restore changes anything).
# Needs: jq (and openssl for encrypted secrets).
# =============================================================================

$global:TkJqDir = Join-Path $global:TkCommonDir 'jq'
$global:TkEncIter = '200000'

# New-TkPrivateDir PATH : create a folder that only the current user can enter.
function New-TkPrivateDir([string]$Path) {
    if (Test-Path -LiteralPath $Path -PathType Container) { return }
    [void](New-Item -ItemType Directory -Force -Path $Path)
    if ($IsLinux -or $IsMacOS) { & chmod 700 $Path 2>$null }
    else {
        try { & icacls $Path /inheritance:r /grant:r "$($env:USERNAME):(OI)(CI)F" 2>$null | Out-Null } catch { Write-TkDebug "could not restrict access to $Path" }
    }
}
function Get-TkBackupGroup([string]$Name) {
    switch -Regex -CaseSensitive ($Name) {
        '^core$' { return @('10:serviceaccounts', '12:roles.rbac.authorization.k8s.io', '13:rolebindings.rbac.authorization.k8s.io', '20:configmaps', '25:persistentvolumeclaims', '30:services', '40:deployments.apps', '41:statefulsets.apps', '42:daemonsets.apps', '46:cronjobs.batch', '50:horizontalpodautoscalers.autoscaling', '55:poddisruptionbudgets.policy', '60:networkpolicies.networking.k8s.io', '65:ingresses.networking.k8s.io') }
        '^rbac$' { return @('10:serviceaccounts', '12:roles.rbac.authorization.k8s.io', '13:rolebindings.rbac.authorization.k8s.io') }
        '^clusterrbac$' { return @('05:clusterroles.rbac.authorization.k8s.io', '06:clusterrolebindings.rbac.authorization.k8s.io') }
        '^istio$' { return @('70:gateways.networking.istio.io', '71:virtualservices.networking.istio.io', '72:destinationrules.networking.istio.io', '73:serviceentries.networking.istio.io', '74:sidecars.networking.istio.io', '75:peerauthentications.security.istio.io', '76:requestauthentications.security.istio.io', '77:authorizationpolicies.security.istio.io', '78:telemetries.telemetry.istio.io', '79:httproutes.gateway.networking.k8s.io') }
        '^keda$' { return @('80:triggerauthentications.keda.sh', '81:scaledobjects.keda.sh', '82:scaledjobs.keda.sh') }
        '^monitoring$' { return @('85:servicemonitors.monitoring.coreos.com', '86:podmonitors.monitoring.coreos.com', '87:prometheusrules.monitoring.coreos.com') }
        '^certs$' { return @('90:issuers.cert-manager.io', '91:certificates.cert-manager.io') }
        '^(none|helm|)$' { return @() }
        '^[0-9][0-9]:' { return @($Name) }
        default { Stop-Tk $global:TkE.General "Library error: unknown backup group '$Name'." }
    }
}
function Get-TkBackupKinds([string]$Groups) {
    $out = @()
    foreach ($g in ($Groups -split ',')) { $out += @(Get-TkBackupGroup $g) }
    return $out
}
function Assert-TkJq {
    if (-not (Test-TkHas 'jq')) { Stop-Tk $global:TkE.Dep 'jq is needed for backups and restores. Install it (install-local-tool --tool jq) and try again.' }
}
# Get-TkPassphraseFile : the passphrase in a private temporary file (path returned).
function Get-TkPassphraseFile {
    $pf = [string]$global:TkOpt['passphrase-file']
    if ($pf -and -not (Test-Path -LiteralPath $pf -PathType Leaf)) { Stop-Tk $global:TkE.Args "Passphrase file not found: $pf" }
    $text = Get-TkSecretText $pf '' '' 'Passphrase for the encrypted Secrets (it is not shown)'
    if (-not $text) { Stop-Tk $global:TkE.Args 'The passphrase is empty.' }
    $tf = New-TkTmpFile 'pw'
    New-TkPrivateFile $tf
    [IO.File]::WriteAllText($tf, $text, (New-Object System.Text.UTF8Encoding($false)))
    return $tf
}
function Clear-TkFile([string]$Path) { if ($Path -and (Test-Path -LiteralPath $Path)) { [IO.File]::WriteAllBytes($Path, (New-Object byte[] 0)) } }
function Get-TkRelFiles([string]$Dir) {
    $root = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd([IO.Path]::DirectorySeparatorChar)
    $rels = @(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object { $_.FullName.Substring($root.Length + 1).Replace('\', '/') } | Where-Object { $_ -cne 'checksums.sha256' })
    $arr = [string[]]$rels
    [Array]::Sort($arr, [StringComparer]::Ordinal)
    return $arr
}
function Write-TkChecksums([string]$Dir) {
    $lines = New-Object System.Collections.ArrayList
    foreach ($rel in (Get-TkRelFiles $Dir)) { [void]$lines.Add((Get-TkSha256 (Join-Path $Dir $rel)) + '  ' + $rel) }
    Set-TkFileText (Join-Path $Dir 'checksums.sha256') (($lines -join "`n") + "`n")
}
function Invoke-TkJq([string[]]$JqArgs, [string]$What) {
    $r = Invoke-TkNative 'jq' $JqArgs
    if ($r.ExitCode -ne 0) { Stop-Tk $global:TkE.General "$What ($($r.StdErr.Trim()))" }
    return $r.StdOut
}
function Write-TkBackupMeta([string]$Dir, [string]$Label, [string]$Groups, [string]$Selector, [string]$Name, [string]$Secrets) {
    $objects = 0
    $inv = Join-Path $Dir 'inventory.tsv'
    if (Test-Path -LiteralPath $inv) { $objects = @(Get-Content -LiteralPath $inv | Where-Object { $_ -ne '' }).Count }
    $ns = [string]$global:TkOpt['namespace']
    $kv = ''
    try { $kv = [string](Invoke-TkK8sServerVersion @()) } catch { $kv = '' }
    $now = Get-TkNowIso; $ctx = Get-TkVal 'CTX'
    $json = Invoke-TkJq @('-n', '--arg', 'tool', 'k8s-platform-toolkit', '--arg', 'version', [string]$global:TkVersion, '--arg', 'created', $now,
        '--arg', 'context', $ctx, '--arg', 'server', (Get-TkVal 'SERVER'), '--arg', 'kubernetes', $kv,
        '--arg', 'namespace', $ns, '--arg', 'label', $Label, '--arg', 'groups', $Groups, '--arg', 'selector', $Selector, '--arg', 'name', $Name,
        '--arg', 'secrets', $Secrets, '--argjson', 'objects', [string]$objects,
        '{tool: $tool, toolVersion: $version, formatVersion: 1, created: $created, source: {context: $context, server: $server, kubernetes: $kubernetes, namespace: $namespace}, selection: {label: $label, groups: $groups, selector: $selector, name: $name}, objects: $objects, secrets: $secrets}') 'Could not write backup.json'
    Set-TkFileText (Join-Path $Dir 'backup.json') ($json.TrimEnd() + "`n")
    $readme = @"
Kubernetes Platform Toolkit backup
==================================
Taken:      $now
Namespace:  $ns   (context: $ctx)
Selection:  $Label

What is in this folder
  backup.json         where this backup comes from
  inventory.tsv       every saved object (kind, name, file)
  dependencies.tsv    what each workload needs (ConfigMaps, Secrets, volumes)
  resources/          the objects, cleaned of cluster-generated fields
  secrets/            names of the Secrets; their values only if you asked
                      for them (--include-secrets), and then encrypted
  checksums.sha256    fingerprints of all files

What is NOT in this folder
  - Data inside volumes and databases. Back those up with
    backup-keycloak-database, backup-postgresql or backup-persistent-data.
  - Secret values, unless secrets/secrets.json.enc exists.
  - Pods, ReplicaSets and other objects that Kubernetes recreates by itself.

Check it:    validate-backup --backup-dir THIS-FOLDER
Restore it:  restore-namespace --namespace TARGET --backup-dir THIS-FOLDER --dry-run
"@
    Set-TkFileText (Join-Path $Dir 'README.txt') (($readme -replace "`r", '') + "`n")
}
function Test-TkDirHasContent([string]$Dir) {
    return ((Test-Path -LiteralPath $Dir) -and (@(Get-ChildItem -LiteralPath $Dir -Force).Count -gt 0))
}

# backup-run DIR LABEL GROUPS SELECTOR NAME SECRETS : see tk_backup_run.
function Invoke-TkBackupRun([string[]]$A) {
    $dir = $A[0]; $real = $A[0]; $label = $A[1]; $groups = $A[2]
    $selector = if ($A.Count -gt 3) { [string]$A[3] } else { '' }
    $name = if ($A.Count -gt 4) { [string]$A[4] } else { '' }
    $secmode = if ($A.Count -gt 5 -and $A[5]) { [string]$A[5] } else { 'auto' }
    $ns = [string]$global:TkOpt['namespace']; $dry = [bool]$global:TkOpt['dry-run']; $incl = [bool]$global:TkOpt['include-secrets']
    Assert-TkJq
    if (-not $ns) { Stop-Tk $global:TkE.Args 'A namespace is required.' }
    if (Test-TkDirHasContent $dir) { Stop-Tk $global:TkE.Conflict "The folder $dir already exists and is not empty. Backups never overwrite each other: choose another --output-dir." }
    if ($incl -and $secmode -eq 'none') { Stop-Tk $global:TkE.Args '--include-secrets does not apply to this script.' }
    if ($dry) { $dir = Join-Path (Get-TkVal 'TMP') 'backup-preview' }
    New-TkPrivateDir $dir
    New-TkPrivateDir (Join-Path $dir 'resources')
    $san = Join-Path $global:TkJqDir 'backup-sanitize.jq'
    $inv = New-Object System.Collections.ArrayList
    $deps = New-Object System.Collections.ArrayList
    $total = 0; $secstate = 'none'
    $selarg = @(); if ($selector) { $selarg = @("--selector=$selector") }
    foreach ($spec in (Get-TkBackupKinds $groups)) {
        $order, $kind = $spec -split ':', 2
        $raw = (Invoke-TkKube $false 0 $false (@('get', $kind, "--namespace=$ns") + $selarg + @('-o', 'json'))) -join "`n"
        if ($global:TkS.Rc -ne 0) {
            if ([string]$global:TkS.Err -cmatch "doesn't have a resource type|could not find the requested resource|no matches for kind") { Write-TkDebug "skip ${kind}: this cluster does not have it"; continue }
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            Write-TkKubeHint $global:TkS.Class; exit $global:TkS.Class
        }
        $rawf = New-TkTmpFile 'raw'
        Set-TkFileText $rawf $raw
        $outf = Join-Path (Join-Path $dir 'resources') "$order-$kind.json"
        $json = Invoke-TkJq @('--arg', 'name', $name, '-f', $san, $rawf) "Could not process the $kind of namespace $ns."
        Set-TkFileText $outf ($json.TrimEnd() + "`n")
        $n = [int](Invoke-TkJq @('.items | length', $outf) 'Could not count the objects.').Trim()
        if ($n -eq 0) { Remove-Item -LiteralPath $outf -Force; continue }
        foreach ($line in ((Invoke-TkJq @('-r', '-f', (Join-Path $global:TkJqDir 'backup-inventory.jq'), $outf) 'Could not list the objects.') -split "`n")) {
            if ($line -ne '') { [void]$inv.Add($line.TrimEnd("`r") + "`tresources/$order-$kind.json") }
        }
        foreach ($line in ((Invoke-TkJq @('-r', '-f', (Join-Path $global:TkJqDir 'backup-dependencies.jq'), $outf) 'Could not list the dependencies.') -split "`n")) {
            if ($line -ne '') { [void]$deps.Add($line.TrimEnd("`r")) }
        }
        $total += $n
        Write-TkErr "  saved $n $kind"
    }
    $secnames = @()
    if ($secmode -ne 'none') {
        $raw = (Invoke-TkKube $false 0 $false (@('get', 'secrets', "--namespace=$ns") + $selarg + @('-o', 'json'))) -join "`n"
        if ($global:TkS.Rc -ne 0) {
            $raw = $null
            if ($global:TkS.Class -eq $global:TkE.Perm -and -not $incl) {
                Invoke-TkWarn @("You may not read Secrets in namespace $ns; their names are missing from this backup.")
            } else {
                if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
                Write-TkKubeHint $global:TkS.Class; exit $global:TkS.Class
            }
        } else {
            # The raw Secrets stay in memory; jq and openssl get them on standard input.
            $r = Invoke-TkNativeIn 'jq' @('-r', '--arg', 'name', $name, '-f', (Join-Path $global:TkJqDir 'backup-secret-names.jq')) $raw
            if ($r.ExitCode -ne 0) { $raw = $null; Stop-Tk $global:TkE.General 'Could not list the Secrets.' }
            $rows = @($r.StdOut -split "`n" | ForEach-Object { $_.TrimEnd("`r") } | Where-Object { $_ -ne '' })
            if ($rows.Count -gt 0) {
                New-TkPrivateDir (Join-Path $dir 'secrets')
                Set-TkFileText (Join-Path (Join-Path $dir 'secrets') 'secrets-inventory.tsv') (($rows -join "`n") + "`n")
                $secnames = @($rows | ForEach-Object { ($_ -split "`t")[0] })
                $secstate = 'names'
                Write-TkErr "  noted $($rows.Count) secret name(s) - without values"
                if ($incl) {
                    if (-not (Test-TkHas 'openssl')) { $raw = $null; Stop-Tk $global:TkE.Dep 'openssl is needed to encrypt the Secrets.' }
                    if ($dry) {
                        Write-TkErr "  PREVIEW: the values of $($rows.Count) secret(s) would be stored encrypted (passphrase not asked in a dry run)"
                    } else {
                        $pw = Get-TkPassphraseFile
                        $enc = Join-Path (Join-Path $dir 'secrets') 'secrets.json.enc'
                        $rj = Invoke-TkNativeIn 'jq' @('--arg', 'name', $name, '-f', $san) $raw
                        $ok = ($rj.ExitCode -eq 0)
                        if ($ok) {
                            $re = Invoke-TkNativeIn 'openssl' @('enc', '-aes-256-cbc', '-pbkdf2', '-iter', $global:TkEncIter, '-md', 'sha256', '-salt', '-pass', "file:$pw", '-out', $enc) $rj.StdOut
                            $ok = ($re.ExitCode -eq 0)
                        }
                        $rj = $null
                        Clear-TkFile $pw
                        if (-not $ok) {
                            $raw = $null
                            if (Test-Path -LiteralPath $enc) { Remove-Item -LiteralPath $enc -Force }
                            Stop-Tk $global:TkE.General 'Encrypting the Secrets failed. Nothing with secret values was written.'
                        }
                        $secstate = 'encrypted'
                        Write-TkErr "  stored $($rows.Count) secret(s) ENCRYPTED in secrets/secrets.json.enc"
                    }
                }
            }
            $raw = $null
        }
    }
    if ($total -eq 0 -and $secstate -eq 'none') {
        # Remove only what this run created: an empty folder.
        $rd = Join-Path $dir 'resources'
        if ((Test-Path -LiteralPath $rd) -and -not (Test-TkDirHasContent $rd)) { Remove-Item -LiteralPath $rd -Force }
        if ((Test-Path -LiteralPath $dir) -and -not (Test-TkDirHasContent $dir)) { Remove-Item -LiteralPath $dir -Force }
        Stop-Tk $global:TkE.NotFound "Nothing matched in namespace ${ns}: no backup was written. Check the namespace, the name and the --selector."
    }
    Set-TkFileText (Join-Path $dir 'inventory.tsv') ($(if ($inv.Count) { ($inv -join "`n") + "`n" } else { '' }))
    $have = @($inv | ForEach-Object { $f = $_ -split "`t"; $f[0] + '/' + $f[1] })
    $dl = New-Object System.Collections.ArrayList
    $uniq = [string[]]@($deps | Select-Object -Unique)
    [Array]::Sort($uniq, [StringComparer]::Ordinal)
    $missing = $false
    foreach ($d in $uniq) {
        $f = $d -split "`t"
        if ($f.Count -lt 2 -or $f[0] -eq '') { continue }
        $state = 'NOT in this backup'
        if ($f[1].StartsWith('Secret/')) {
            if ($secnames -ccontains $f[1].Substring(7)) {
                $state = if ($secstate -eq 'encrypted') { 'in this backup (encrypted)' } else { 'name only - value NOT in this backup' }
            }
        } elseif ($have -ccontains $f[1]) { $state = 'in this backup' }
        if ($state -cmatch 'NOT in this backup') { $missing = $true }
        [void]$dl.Add($f[0] + "`t" + $f[1] + "`t" + $state)
    }
    Set-TkFileText (Join-Path $dir 'dependencies.tsv') ($(if ($dl.Count) { ($dl -join "`n") + "`n" } else { '' }))
    Write-TkBackupMeta $dir $label $groups $selector $name $secstate
    Write-TkChecksums $dir
    if ($dry) {
        Write-TkErr "DRY RUN: this is what a backup would contain. Nothing was written to $real."
        Write-Output "KIND`tNAME"
        foreach ($l in $inv) { $f = $l -split "`t"; Write-Output ($f[0] + "`t" + $f[1]) }
        return
    }
    Write-TkErr "Backup written: $dir"
    Write-TkErr "  $total object(s); secrets: $secstate. Check it with: validate-backup --backup-dir $dir"
    if ($missing) { Invoke-TkWarn @('Some workloads need objects whose content is not in this backup (see dependencies.tsv). A restore cannot recreate them.') }
    Write-Output $dir
}

# backup-helm DIR RELEASE : see tk_backup_helm.
function Invoke-TkBackupHelm([string[]]$A) {
    $dir = $A[0]; $rel = $A[1]; $ns = [string]$global:TkOpt['namespace']
    Assert-TkJq
    if (Test-TkDirHasContent $dir) { Stop-Tk $global:TkE.Conflict "The folder $dir already exists and is not empty. Backups never overwrite each other: choose another --output-dir." }
    $r = Invoke-TkNative 'helm' (Get-TkHelmArgs @('list', "--namespace=$ns", ('--filter=^' + $rel + '$'), '--output=json'))
    if ($r.ExitCode -ne 0) { if ($r.StdErr) { Write-TkErr $r.StdErr }; exit $global:TkE.Helm }
    $lf = New-TkTmpFile 'hlist'
    Set-TkFileText $lf $r.StdOut
    if ([int](Invoke-TkJq @('length', $lf) 'Could not read the release list.').Trim() -eq 0) { Stop-Tk $global:TkE.NotFound "Helm release $rel was not found in namespace $ns." }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "DRY RUN: would save the chart version and values of release $rel to $dir. Nothing was written."
        Write-Output ((Invoke-TkJq @('-r', '.[0] | "release \(.name)  chart \(.chart)  app version \(.app_version)  revision \(.revision)  status \(.status)"', $lf) 'Could not read the release.').TrimEnd())
        return
    }
    $hd = Join-Path (Join-Path $dir 'helm') $rel
    New-TkPrivateDir $dir
    New-TkPrivateDir (Join-Path $dir 'helm')
    New-TkPrivateDir $hd
    $rj = Invoke-TkJq @('.[0] | {name, namespace, revision, updated, status, chart, appVersion: .app_version, chartName: (.chart | sub("-[0-9][^-]*(-[A-Za-z0-9.]+)?$"; "")), chartVersion: (.chart | capture("-(?<v>[0-9][^-]*(-[A-Za-z0-9.]+)?)$").v)}', $lf) 'Could not read the release.'
    Set-TkFileText (Join-Path $hd 'release.json') ($rj.TrimEnd() + "`n")
    $v = Invoke-TkNative 'helm' (Get-TkHelmArgs @('get', 'values', $rel, "--namespace=$ns", '--output=yaml'))
    if ($v.ExitCode -ne 0) { if ($v.StdErr) { Write-TkErr $v.StdErr }; exit $global:TkE.Helm }
    $plain = ($v.StdOut -replace "`r", '')
    $masked = (@($plain -split "`n" | ForEach-Object { Hide-TkSecrets $_ }) -join "`n")
    $state = 'masked'
    if ($masked -ceq $plain) {
        Set-TkFileText (Join-Path $hd 'values.yaml') $plain; $state = 'complete'
    } else {
        Set-TkFileText (Join-Path $hd 'values.masked.yaml') ($masked.TrimEnd("`n") + "`n")
        if ($global:TkOpt['include-secrets']) {
            if (-not (Test-TkHas 'openssl')) { Stop-Tk $global:TkE.Dep 'openssl is needed to encrypt the values.' }
            $pw = Get-TkPassphraseFile
            $re = Invoke-TkNativeIn 'openssl' @('enc', '-aes-256-cbc', '-pbkdf2', '-iter', $global:TkEncIter, '-md', 'sha256', '-salt', '-pass', "file:$pw", '-out', (Join-Path $hd 'values.yaml.enc')) $plain
            Clear-TkFile $pw
            if ($re.ExitCode -ne 0) { Stop-Tk $global:TkE.General 'Encrypting the values failed.' }
            $state = 'encrypted'
        }
    }
    $plain = $null; $v = $null
    Set-TkFileText (Join-Path $dir 'inventory.tsv') ("HelmRelease`t$rel`thelm/$rel/release.json`n")
    Set-TkFileText (Join-Path $dir 'dependencies.tsv') ''
    Write-TkBackupMeta $dir "helm release $rel" 'helm' '' $rel $state
    Write-TkChecksums $dir
    Write-TkErr "Backup written: $dir"
    $chart = (Invoke-TkJq @('-r', '.chart', (Join-Path $hd 'release.json')) 'Could not read the release.').Trim()
    switch ($state) {
        'complete' { Write-TkErr "  Chart $chart; the values contain nothing that looks like a secret and were saved as they are." }
        'masked' { Invoke-TkWarn @('Values that look like passwords or keys were replaced by *** (values.masked.yaml). To be able to restore the release from this backup, run again with --include-secrets, or keep your own values file.') }
        'encrypted' { Write-TkErr "  Chart $chart; the full values are stored ENCRYPTED (values.yaml.enc), a masked copy is readable." }
    }
    Write-Output $dir
}

function Assert-TkBackupDir([string]$Dir) {
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { Stop-Tk $global:TkE.NotFound "Backup folder not found: $Dir" }
    if (-not (Test-Path -LiteralPath (Join-Path $Dir 'backup.json'))) { Stop-Tk $global:TkE.Validation "$Dir is not a backup made by this toolkit (backup.json is missing)." }
}
function Get-TkResourceFiles([string]$Dir, [string]$Filter) {
    $rd = Join-Path $Dir 'resources'
    if (-not (Test-Path -LiteralPath $rd)) { return @() }
    $names = [string[]]@(Get-ChildItem -LiteralPath $rd -Filter '*.json' -File | ForEach-Object { $_.Name })
    [Array]::Sort($names, [StringComparer]::Ordinal)
    return @($names | Where-Object { $Filter -eq 'all' -or $_ -cmatch $Filter } | ForEach-Object { Join-Path $rd $_ })
}
# Invoke-TkBackupValidate DIR : one line per problem; nothing when all is well.
function Invoke-TkBackupValidate([string[]]$A) {
    $dir = $A[0]
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return "the folder does not exist: $dir" }
    if (-not (Test-TkHas 'jq')) { $global:TkS.Err = 'jq: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $out = New-Object System.Collections.ArrayList
    $bj = Join-Path $dir 'backup.json'
    if (-not (Test-Path -LiteralPath $bj)) { [void]$out.Add('backup.json is missing') }
    elseif ((Invoke-TkNative 'jq' @('-e', '.formatVersion == 1 and (.source.namespace | type) == "string"', $bj)).ExitCode -ne 0) { [void]$out.Add('backup.json is damaged or has an unknown format') }
    $cs = Join-Path $dir 'checksums.sha256'
    if (-not (Test-Path -LiteralPath $cs)) {
        [void]$out.Add('checksums.sha256 is missing: the files cannot be verified')
    } else {
        $seen = @()
        foreach ($line in (Get-Content -LiteralPath $cs)) {
            if ($line -cnotmatch '^([0-9a-f]+)\s+(.+)$') { continue }
            $hash = $Matches[1]; $path = $Matches[2]
            $seen += $path
            $full = Join-Path $dir $path
            if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { [void]$out.Add("missing file: $path") }
            elseif ((Get-TkSha256 $full) -cne $hash) { [void]$out.Add("changed since the backup was taken: $path") }
        }
        foreach ($rel in (Get-TkRelFiles $dir)) { if ($seen -cnotcontains $rel) { [void]$out.Add("file not covered by the checksums (added later?): $rel") } }
    }
    foreach ($f in (Get-TkResourceFiles $dir 'all')) {
        if ((Invoke-TkNative 'jq' @('-e', '.kind == "List" and (.items | type) == "array"', $f)).ExitCode -ne 0) { [void]$out.Add('not a readable object list: resources/' + (Split-Path -Leaf $f)) }
    }
    return ($out -join "`n")
}
# Invoke-TkBackupSummary DIR : facts about a backup as "label<TAB>value" rows.
function Invoke-TkBackupSummary([string[]]$A) {
    $dir = $A[0]
    $global:TkS.Rc = 0
    if (-not (Test-TkHas 'jq')) { $global:TkS.Err = 'jq: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $bj = Join-Path $dir 'backup.json'
    if (-not (Test-Path -LiteralPath $bj)) { $global:TkS.Err = "backup.json is missing in $dir"; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 1; return '' }
    $r = Invoke-TkNative 'jq' @('-r', '["Taken", .created], ["Source context", .source.context], ["Source server", .source.server], ["Source namespace", .source.namespace], ["Kubernetes version", .source.kubernetes], ["Selection", .selection.label], ["Selector", (if .selection.selector == "" then "(none)" else .selection.selector end)], ["Objects", (.objects | tostring)], ["Secrets", (if .secrets == "none" then "none" elif .secrets == "names" then "names only - values are NOT in the backup" elif .secrets == "encrypted" then "values included, ENCRYPTED" else .secrets end)] | @tsv', $bj)
    $lines = New-Object System.Collections.ArrayList
    foreach ($l in ($r.StdOut -split "`n")) { if ($l.Trim() -ne '') { [void]$lines.Add($l.TrimEnd("`r")) } }
    $inv = Join-Path $dir 'inventory.tsv'
    if ((Test-Path -LiteralPath $inv) -and (Get-Item -LiteralPath $inv).Length -gt 0) {
        $kinds = [string[]]@(Get-Content -LiteralPath $inv | Where-Object { $_ -ne '' } | ForEach-Object { ($_ -split "`t")[0] })
        [Array]::Sort($kinds, [StringComparer]::Ordinal)
        $parts = @($kinds | Group-Object -CaseSensitive | ForEach-Object { "$($_.Count) $($_.Name)" })
        [void]$lines.Add("Kinds`t" + ($parts -join ', '))
    }
    $si = Join-Path (Join-Path $dir 'secrets') 'secrets-inventory.tsv'
    if (Test-Path -LiteralPath $si) { [void]$lines.Add("Secret names noted`t" + @(Get-Content -LiteralPath $si | Where-Object { $_ -ne '' }).Count) }
    return ($lines -join "`n")
}
# Invoke-TkBackupField DIR JQ-PATH : one value from backup.json.
function Invoke-TkBackupField([string[]]$A) {
    $global:TkS.Rc = 0
    if (-not (Test-TkHas 'jq')) { $global:TkS.Err = 'jq: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $bj = Join-Path $A[0] 'backup.json'
    if (-not (Test-Path -LiteralPath $bj)) { $global:TkS.Err = "backup.json is missing in $($A[0])"; $global:TkS.Class = $global:TkE.Validation; $global:TkS.Rc = 1; return '' }
    return (Invoke-TkNative 'jq' @('-r', ($A[1] + ' // empty'), $bj)).StdOut.TrimEnd()
}
# Invoke-TkRestoreConflicts DIR NAMESPACE [FILTER] : existing objects, "kind/name" per line.
function Invoke-TkRestoreConflicts([string[]]$A) {
    $filter = if ($A.Count -gt 2 -and $A[2]) { $A[2] } else { 'all' }
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    $out = New-Object System.Collections.ArrayList
    foreach ($f in (Get-TkResourceFiles $A[0] $filter)) {
        $r = Invoke-TkKube $false 0 $false @('get', '-f', $f, "--namespace=$($A[1])", '-o', 'name', '--ignore-not-found')
        if ($global:TkS.Rc -ne 0) { return '' }
        foreach ($l in @($r)) { if ([string]$l -ne '') { [void]$out.Add([string]$l) } }
    }
    return ($out -join "`n")
}
# Invoke-TkRestoreMissing DIR NAMESPACE [FILTER] : objects that do not exist, "Kind/name" per line.
function Invoke-TkRestoreMissing([string[]]$A) {
    $filter = if ($A.Count -gt 2 -and $A[2]) { $A[2] } else { 'all' }
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    if (-not (Test-TkHas 'jq')) { $global:TkS.Err = 'jq: command not found'; $global:TkS.Class = $global:TkE.Dep; $global:TkS.Rc = 127; return '' }
    $out = New-Object System.Collections.ArrayList
    foreach ($f in (Get-TkResourceFiles $A[0] $filter)) {
        $have = @(Invoke-TkKube $false 0 $false @('get', '-f', $f, "--namespace=$($A[1])", '-o', 'name', '--ignore-not-found') | ForEach-Object { [string]$_ })
        if ($global:TkS.Rc -ne 0) { return '' }
        $names = (Invoke-TkNative 'jq' @('-r', '-f', (Join-Path $global:TkJqDir 'restore-names.jq'), $f)).StdOut
        foreach ($l in ($names -split "`n")) {
            $c = $l.TrimEnd("`r") -split "`t"
            if ($c.Count -lt 2) { continue }
            if (@($have | Where-Object { $_.EndsWith('/' + $c[1]) }).Count -eq 0) { [void]$out.Add($c[0] + '/' + $c[1]) }
        }
    }
    return ($out -join "`n")
}
# restore-run DIR FILTER : see tk_restore_run.
function Invoke-TkRestoreRun([string[]]$A) {
    $dir = $A[0]
    $filter = if ($A.Count -gt 1 -and $A[1]) { $A[1] } else { 'all' }
    $ns = [string]$global:TkOpt['namespace']
    $mode = if ($global:TkOpt['if-exists']) { [string]$global:TkOpt['if-exists'] } else { 'fail' }
    $dry = [bool]$global:TkOpt['dry-run']; $incl = [bool]$global:TkOpt['include-secrets']
    Assert-TkJq
    Assert-TkBackupDir $dir
    if (-not $ns) { Stop-Tk $global:TkE.Args 'A target namespace is required.' }
    $problems = Invoke-TkBackupValidate @($dir)
    if ($problems) {
        Write-TkErr $problems
        Stop-Tk $global:TkE.Validation 'The backup failed its integrity check (see above). Nothing was restored.'
    }
    $src = (Invoke-TkJq @('-r', '.source.namespace', (Join-Path $dir 'backup.json')) 'Could not read backup.json.').Trim()
    $files = @(Get-TkResourceFiles $dir $filter)
    if ($files.Count -eq 0 -and -not $incl) { Stop-Tk $global:TkE.NotFound 'This backup holds nothing of the requested kind.' }
    [void](Invoke-TkKube $false 0 $false @('get', 'namespace', $ns, '-o', 'name'))
    if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkE.NotFound "The target namespace $ns does not exist. Create it first (create-namespace), with the labels it needs - for example for sidecar injection." }
    # --- pass 1: what already exists? is every kind known to this cluster?
    $exists = @{}
    $allex = New-Object System.Collections.ArrayList
    foreach ($f in $files) {
        $leaf = Split-Path -Leaf $f
        $r = @(Invoke-TkKube $false 0 $false @('get', '-f', $f, "--namespace=$ns", '-o', 'name', '--ignore-not-found') | ForEach-Object { [string]$_ } | Where-Object { $_ -ne '' })
        if ($global:TkS.Rc -ne 0) {
            if ([string]$global:TkS.Err -cmatch "no matches for kind|resource mapping not found|doesn't have a resource type") {
                Stop-Tk $global:TkE.Unsupported "The target cluster does not know the kind in $leaf (its CRDs are not installed). Install the component first, or leave this kind out. Nothing was restored."
            }
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            Write-TkKubeHint $global:TkS.Class; exit $global:TkS.Class
        }
        $exists[$leaf] = $r
        foreach ($e in $r) { [void]$allex.Add($e) }
    }
    $si = Join-Path (Join-Path $dir 'secrets') 'secrets-inventory.tsv'
    if ($incl -and (Test-Path -LiteralPath $si)) {
        foreach ($row in (Get-Content -LiteralPath $si)) {
            $sname = ($row -split "`t")[0]
            if (-not $sname) { continue }
            $r = @(Invoke-TkKube $false 0 $false @('get', 'secret', $sname, "--namespace=$ns", '-o', 'name', '--ignore-not-found') | ForEach-Object { [string]$_ } | Where-Object { $_ -ne '' })
            if ($global:TkS.Rc -ne 0) { if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }; Write-TkKubeHint $global:TkS.Class; exit $global:TkS.Class }
            foreach ($e in $r) { [void]$allex.Add($e) }
        }
    }
    if ($allex.Count -gt 0) {
        switch ($mode) {
            'fail' {
                Write-TkErr "These objects already exist in namespace ${ns}:"
                foreach ($e in $allex) { Write-TkErr "  $e" }
                Stop-Tk $global:TkE.Conflict "$($allex.Count) object(s) of the backup already exist. Nothing was restored. Choose --if-exists skip (keep what is there) or --if-exists overwrite (replace it with the backup)."
            }
            'skip' { Write-TkErr "$($allex.Count) existing object(s) are kept as they are (--if-exists skip)." }
            'overwrite' { Invoke-TkWarn @("$($allex.Count) existing object(s) will be replaced by the backup (--if-exists overwrite).") }
        }
    }
    if ($src -cne $ns) {
        Write-TkErr "Restoring into ANOTHER namespace: backup from '$src', target '$ns'."
        $pat = 'ns/' + [regex]::Escape($src) + '/|\.' + [regex]::Escape($src) + '\.svc|"namespace": *"' + [regex]::Escape($src) + '"|"' + [regex]::Escape($src) + '/[a-z0-9*.-]+"'
        $hits = ''
        foreach ($f in $files) { if ([regex]::IsMatch([IO.File]::ReadAllText($f), $pat)) { $hits += (Split-Path -Leaf $f) + ' ' } }
        if ($hits) { Invoke-TkWarn @("These files still name the old namespace '$src' inside the objects (host names, principals, references): ${hits}- review them after the restore; they are not rewritten.") }
    }
    if (-not $dry) { Invoke-TkConfirm @("Restore from $dir into namespace $ns ($mode existing objects).") }
    # --- pass 2: apply in restore order
    $applied = 0
    $rt = Join-Path $global:TkJqDir 'restore-retarget.jq'
    foreach ($f in $files) {
        $leaf = Split-Path -Leaf $f
        $tmpf = Join-Path (Get-TkVal 'TMP') "apply-$leaf"
        if ($mode -eq 'skip') {
            $exf = Join-Path (Get-TkVal 'TMP') "exists-$leaf.txt"
            Set-TkFileText $exf ((@($exists[$leaf]) -join "`n") + "`n")
            $json = Invoke-TkJq @('--arg', 'src', $src, '--arg', 'dst', $ns, '--rawfile', 'skip', $exf, '-f', $rt, $f) "Could not prepare $leaf."
        } else {
            $json = Invoke-TkJq @('--arg', 'src', $src, '--arg', 'dst', $ns, '--arg', 'skip', '', '-f', $rt, $f) "Could not prepare $leaf."
        }
        Set-TkFileText $tmpf $json
        if ([int](Invoke-TkJq @('.items | length', $tmpf) 'Could not count the objects.').Trim() -eq 0) { continue }
        if ($dry) { $r = Invoke-TkKube $false 0 $false @('apply', "--namespace=$ns", '-f', $tmpf, '--dry-run=server') }
        else { $r = Invoke-TkKube $false 2 $false @('apply', "--namespace=$ns", '-f', $tmpf) }
        if ($r) { Write-Output $r }
        if ($global:TkS.Rc -ne 0) {
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            if ($applied -gt 0 -and -not $dry) { Stop-Tk $global:TkE.Partial "The restore stopped at $leaf after $applied file(s). Earlier files ARE applied. Fix the problem and run again with --if-exists skip." }
            Write-TkKubeHint $global:TkS.Class; exit $global:TkS.Class
        }
        $applied++
    }
    # --- Secrets
    $enc = Join-Path (Join-Path $dir 'secrets') 'secrets.json.enc'
    if ($incl) {
        if (-not (Test-Path -LiteralPath $enc)) { Stop-Tk $global:TkE.NotFound 'This backup holds no encrypted Secrets (it was taken without --include-secrets).' }
        if (-not (Test-TkHas 'openssl')) { Stop-Tk $global:TkE.Dep 'openssl is needed to decrypt the Secrets.' }
        if ($dry) {
            Write-TkErr 'PREVIEW: the encrypted Secrets would be decrypted in memory and applied (the passphrase is not asked in a dry run).'
        } else {
            $pw = Get-TkPassphraseFile
            # Decrypted data stays in memory and reaches kubectl on standard input.
            $d = Invoke-TkNative 'openssl' @('enc', '-d', '-aes-256-cbc', '-pbkdf2', '-iter', $global:TkEncIter, '-md', 'sha256', '-pass', "file:$pw", '-in', $enc)
            Clear-TkFile $pw
            $okJson = $false
            if ($d.ExitCode -eq 0) { $okJson = ((Invoke-TkNativeIn 'jq' @('-e', '.kind == "List"') $d.StdOut).ExitCode -eq 0) }
            if (-not $okJson) { $d = $null; Stop-Tk $global:TkE.Auth 'The Secrets could not be decrypted: wrong passphrase, or the file is damaged. No Secret was restored.' }
            $verb = if ($mode -eq 'overwrite') { 'apply' } else { 'create' }
            $full = Get-TkKubeArgs $false 2 @($verb, "--namespace=$ns", '-f', '-')
            Write-TkDebug ('run: kubectl ' + ($full -join ' ') + ' (decrypted Secrets on standard input)')
            $ra = Invoke-TkNativeIn 'kubectl' $full $d.StdOut
            $d = $null
            $rc = $ra.ExitCode
            if ($rc -ne 0 -and $verb -eq 'create') {
                $other = @($ra.StdErr -split "`n" | Where-Object { $_.Trim() -ne '' -and $_ -cnotmatch 'AlreadyExists' })
                if ($other.Count -eq 0) { $rc = 0 }
            }
            if ($rc -ne 0) {
                Write-TkErr (($ra.StdErr -split "`n" | ForEach-Object { $_ -creplace 'data:.*', 'data: (hidden)' }) -join "`n")
                Stop-Tk $global:TkE.Partial 'Restoring the Secrets failed (see above). The other objects are restored.'
            }
            Write-TkErr 'Secrets restored from the encrypted file (values not shown).'
        }
    } elseif ((Test-Path -LiteralPath $si) -and $filter -eq 'all') {
        $names = @(Get-Content -LiteralPath $si | Where-Object { $_ -ne '' } | ForEach-Object { ($_ -split "`t")[0] })
        Invoke-TkWarn @("$($names.Count) Secret(s) of the backup were NOT restored: " + (($names -join ' ') + ' '))
        if (Test-Path -LiteralPath $enc) { Write-TkErr '  Their values are in the backup, encrypted: run again with --include-secrets and the passphrase.' }
        else { Write-TkErr '  Their values are not in the backup. Create them again (for example create-keycloak-client-secret, create-postgresql-secret, create-secret-from-file).' }
    }
    if ($dry) { Write-TkErr "DRY RUN: the API server checked $applied file(s) for namespace $ns. Nothing was changed." }
    else { Write-TkErr "Restored $applied file(s) into namespace $ns. Check the result: verify-restore --namespace $ns --backup-dir $dir" }
}
# backup-decrypt-values DIR RELEASE OUTFILE : see tk_backup_decrypt_values.
function Invoke-TkBackupDecryptValues([string[]]$A) {
    $enc = Join-Path (Join-Path (Join-Path $A[0] 'helm') $A[1]) 'values.yaml.enc'
    if (-not (Test-Path -LiteralPath $enc)) { Stop-Tk $global:TkE.NotFound "This backup holds no encrypted values for release $($A[1])." }
    if (-not (Test-TkHas 'openssl')) { Stop-Tk $global:TkE.Dep 'openssl is needed to decrypt the values.' }
    $pw = Get-TkPassphraseFile
    New-TkPrivateFile $A[2]
    $r = Invoke-TkNative 'openssl' @('enc', '-d', '-aes-256-cbc', '-pbkdf2', '-iter', $global:TkEncIter, '-md', 'sha256', '-pass', "file:$pw", '-in', $enc, '-out', $A[2])
    Clear-TkFile $pw
    if ($r.ExitCode -ne 0) { Clear-TkFile $A[2]; Stop-Tk $global:TkE.Auth 'The values could not be decrypted: wrong passphrase, or the file is damaged.' }
}
