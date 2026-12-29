# =============================================================================
# Tk.Domain.ps1 - helpers for Keycloak (Admin REST API), Prometheus (HTTP API),
# certificates (OpenSSL / keytool) and component detection.
# =============================================================================

# Functions used as "fn" probes take one string array and return text. They
# signal failure by setting $global:TkS.Rc to a non-zero value.
function Set-TkFnFail { $global:TkS.Rc = 1 }

# --- Local tools -----------------------------------------------------------------------
function Get-TkRequirements {
    $rows = @()
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'tool-requirements.tsv'))) {
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        $c = $line.Split("`t")
        if ($c.Count -ge 7) { $rows += , $c }
    }
    return $rows
}
function Get-TkToolName([string]$Tool) {
    if ($Tool -eq 'python3' -and -not (Test-TkHas 'python3') -and (Test-TkHas 'python')) { return 'python' }
    return $Tool
}
function Get-TkToolRawVersion([string]$Tool) {
    $t = Get-TkToolName $Tool
    $a = @('--version')
    switch ($Tool) {
        'kubectl' { $a = @('version', '--client') }
        'helm' { $a = @('version', '--short') }
        'kind' { $a = @('version') }
        'istioctl' { $a = @('version', '--remote=false') }
        'java' { $a = @('-version') }
        'keytool' { $t = 'java'; $a = @('-version') }
        'mvn' { $a = @('-v') }
        'openssl' { $a = @('version') }
        'bash' { $a = @('--version') }
    }
    if ($Tool -eq 'pwsh' -or $Tool -eq 'powershell') { return "PowerShell $($PSVersionTable.PSVersion)" }
    $r = Invoke-TkNative $t $a
    $text = ($r.StdOut + "`n" + $r.StdErr).Trim()
    if ($t -eq 'java') { $text = (@($text -split "`n" | Where-Object { $_ -match ' version "' }) -join "`n") }
    if ($t -eq 'mvn') { $text = (@($r.StdOut -split "`n" | Where-Object { $_ -match 'maven' } | Select-Object -First 1) -join "`n") }
    return $text
}
function Get-TkToolVersion([string]$Tool) {
    if ($Tool -ne 'pwsh' -and $Tool -ne 'powershell' -and -not (Test-TkHas (Get-TkToolName $Tool))) {
        if ($Tool -ne 'keytool' -or -not (Test-TkHas 'java')) { return $null }
    }
    $raw = ((Get-TkToolRawVersion $Tool) -split "`n" | Select-Object -First 5) -join "`n"
    $m = [regex]::Match($raw, '[0-9]+(\.[0-9]+)+')
    if (-not $m.Success) { $m = [regex]::Match($raw, '[0-9]+') }
    if (-not $m.Success) { return $null }
    return $m.Value
}
function Invoke-TkToolVersion([string[]]$A) {
    $v = Get-TkToolVersion $A[0]
    if ($null -eq $v) { Set-TkFnFail; return '' }
    return $v
}
function Invoke-TkToolPath([string[]]$A) {
    $c = Get-Command -Name (Get-TkToolName $A[0]) -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $c) { Set-TkFnFail; return '' }
    return $c.Source
}
function Test-TkVersionGe([string]$Va, [string]$Vb) {
    $pa = $Va.Split('.'); $pb = $Vb.Split('.')
    for ($i = 0; $i -lt 4; $i++) {
        $x = 0; $y = 0
        if ($i -lt $pa.Count) { [void][long]::TryParse(($pa[$i] -replace '[^0-9].*$', ''), [ref]$x) }
        if ($i -lt $pb.Count) { [void][long]::TryParse(($pb[$i] -replace '[^0-9].*$', ''), [ref]$y) }
        if ($x -gt $y) { return $true }
        if ($x -lt $y) { return $false }
    }
    return $true
}
function Get-TkToolMinimum([string]$Tool) {
    foreach ($c in (Get-TkRequirements)) { if ($c[0] -ceq $Tool) { return $c[2] } }
    return ''
}
function Invoke-TkToolAtLeast([string[]]$A) {
    $v = Get-TkToolVersion $A[0]
    if ($null -eq $v) { Set-TkFnFail; return 'not installed' }
    $min = ''; if ($A.Count -gt 1) { $min = $A[1] }
    if (-not $min) { $min = Get-TkToolMinimum $A[0] }
    $shown = $min; if (-not $shown) { $shown = 'none' }
    if ($min -and -not (Test-TkVersionGe $v $min)) { Set-TkFnFail }
    return "installed $v, minimum $shown"
}
function Invoke-TkToolsTable([string[]]$A) {
    $filter = 'all'; if ($A.Count -gt 0 -and $A[0]) { $filter = $A[0] }
    $out = @()
    foreach ($c in (Get-TkRequirements)) {
        $tool = $c[0]; $need = $c[1]; $min = $c[2]
        if ($filter -eq 'required' -and $need -eq 'optional') { continue }
        if ($filter -ne 'all' -and $filter -ne 'required' -and $tool -cne $filter) { continue }
        $path = ''
        $cmd = Get-Command -Name (Get-TkToolName $tool) -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $path = $cmd.Source }
        $v = Get-TkToolVersion $tool
        if ($null -ne $v) { if (Test-TkVersionGe $v $min) { $status = 'OK' } else { $status = 'TOO-OLD' } }
        else { $v = ''; $status = 'MISSING'; if ($need -eq 'optional') { $status = 'NOT-INSTALLED' } }
        if ($tool -eq 'jq' -and $status -eq 'MISSING') { $status = 'NOT-NEEDED' }
        $out += ($tool, $need, $v, $min, $status, $c[3], $path -join "`t")
    }
    return ($out -join "`n")
}
function Invoke-TkInstallInstructions([string[]]$A) {
    foreach ($c in (Get-TkRequirements)) {
        if ($c[0] -cne $A[0]) { continue }
        $out = @("Tool      : $($c[0]) ($($c[1]), minimum $($c[2]))", "Used for  : $($c[3])", "Official  : $(Get-TkInstallHint $c[0])")
        if ($c[4] -ne '-') { $out += "Windows   : winget install --id $($c[4]) --exact" }
        if ($c[5] -ne '-') { $out += "macOS     : brew install $($c[5])" }
        if ($c[6] -ne '-') { $out += "Debian/Ubuntu: sudo apt-get install $($c[6])   (check that the packaged version meets the minimum)" }
        return ($out -join "`n")
    }
    Set-TkFnFail
    return "No installation notes for `"$($A[0])`". See docs/03-Tool-Installation.md."
}
function Invoke-TkInstallTool([string[]]$A) {
    $tool = $A[0]; $cmd = $null; $os = Get-TkOs
    foreach ($c in (Get-TkRequirements)) {
        if ($c[0] -cne $tool) { continue }
        if ($os -eq 'windows' -and $c[4] -ne '-' -and (Test-TkHas 'winget')) { $cmd = @('winget', 'install', '--id', $c[4], '--exact') }
        elseif ($os -eq 'macos' -and $c[5] -ne '-' -and (Test-TkHas 'brew')) { $cmd = @('brew', 'install') + $c[5].Split(' ') }
        elseif ($os -eq 'linux' -and $c[6] -ne '-' -and (Test-TkHas 'apt-get')) { $cmd = @('sudo', 'apt-get', 'install', '-y', $c[6]) }
    }
    if (-not $cmd) {
        Write-Output ((Invoke-TkInstallInstructions @($tool)) -split "`n")
        Stop-Tk $global:TkE.Unsupported "No supported package manager command for $tool on this system. Follow the official instructions above."
    }
    Write-TkErr ("This will run: " + ($cmd -join ' '))
    Write-TkErr 'It changes software installed on this computer.'
    Invoke-TkConfirm @("Install $tool now?")
    Invoke-TkExec $cmd
}

# --- Operating system facts -----------------------------------------------------------
function Invoke-TkOsInfo([string[]]$A) {
    switch ($A[0]) {
        'os' { return (Get-TkOs) }
        'arch' { return (Get-TkArch) }
        'kernel' { return [string][Environment]::OSVersion.VersionString }
        'shell' { return "PowerShell $($PSVersionTable.PSVersion)" }
        'pretty' {
            if ($IsLinux -and (Test-Path '/etc/os-release')) {
                foreach ($l in [IO.File]::ReadAllLines('/etc/os-release')) { if ($l.StartsWith('PRETTY_NAME=')) { return $l.Substring(12).Trim('"') } }
            }
            try { return [string][System.Runtime.InteropServices.RuntimeInformation]::OSDescription } catch { return [string][Environment]::OSVersion.VersionString }
        }
        'supported' {
            $v = "$(Get-TkOs)/$(Get-TkArch)"
            if (@('linux/amd64', 'linux/arm64', 'macos/amd64', 'macos/arm64', 'windows/amd64', 'windows/arm64') -cnotcontains $v) { Set-TkFnFail }
            return $v
        }
    }
    return ''
}
function Invoke-TkMemAvailableMb([string[]]$A) {
    try {
        if ($IsLinux) {
            foreach ($l in [IO.File]::ReadAllLines('/proc/meminfo')) { if ($l -match '^MemAvailable:\s+(\d+)') { return [string][math]::Floor([long]$Matches[1] / 1024) } }
        } elseif ($IsMacOS) {
            $r = Invoke-TkNative 'vm_stat' @()
            $ps = 4096; $free = 0; $inactive = 0
            foreach ($l in ($r.StdOut -split "`n")) {
                if ($l -match 'page size of (\d+)') { $ps = [long]$Matches[1] }
                if ($l -match '^Pages free:\s+(\d+)') { $free = [long]$Matches[1] }
                if ($l -match '^Pages inactive:\s+(\d+)') { $inactive = [long]$Matches[1] }
            }
            return [string][math]::Floor(($free + $inactive) * $ps / 1048576)
        } else {
            $os = Get-CimInstance -ClassName Win32_OperatingSystem
            return [string][math]::Floor($os.FreePhysicalMemory / 1024)
        }
    } catch { }
    Set-TkFnFail
    return ''
}
function Invoke-TkMemTotalMb([string[]]$A) {
    try {
        if ($IsLinux) {
            foreach ($l in [IO.File]::ReadAllLines('/proc/meminfo')) { if ($l -match '^MemTotal:\s+(\d+)') { return [string][math]::Floor([long]$Matches[1] / 1024) } }
        } elseif ($IsMacOS) {
            $r = Invoke-TkNative 'sysctl' @('-n', 'hw.memsize')
            return [string][math]::Floor([long]$r.StdOut.Trim() / 1048576)
        } else {
            $os = Get-CimInstance -ClassName Win32_OperatingSystem
            return [string][math]::Floor($os.TotalVisibleMemorySize / 1024)
        }
    } catch { }
    Set-TkFnFail
    return ''
}
function Invoke-TkDiskAvailableMb([string[]]$A) {
    $p = '.'; if ($A.Count -gt 0 -and $A[0]) { $p = $A[0] }
    try {
        $full = (Resolve-Path -LiteralPath $p).ProviderPath
        $drive = New-Object System.IO.DriveInfo ([IO.Path]::GetPathRoot($full))
        if ($IsLinux -or $IsMacOS) {
            $r = Invoke-TkNative 'df' @('-Pk', $full)
            $line = @($r.StdOut -split "`n")[1]
            return [string][math]::Floor([long](@($line -split '\s+')[3]) / 1024)
        }
        return [string][math]::Floor($drive.AvailableFreeSpace / 1048576)
    } catch { }
    Set-TkFnFail
    return ''
}
function Invoke-TkCpuCount([string[]]$A) { return [string][Environment]::ProcessorCount }

# --- Kubernetes version facts ----------------------------------------------------------
function Get-TkK8sClientMinor {
    $v = Get-TkToolVersion 'kubectl'
    if ($null -eq $v) { return $null }
    $p = $v.Split('.'); return "$($p[0]).$($p[1])"
}
function Get-TkK8sServerVersion {
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 0 @('version', '-o', 'json'))
    if ($r.ExitCode -ne 0) { return $null }
    $m = [regex]::Match(($r.StdOut -replace "`n", ''), '"serverVersion"[^}]*"gitVersion":\s*"v?([^"]+)"')
    if (-not $m.Success) { return $null }
    return $m.Groups[1].Value
}
function Invoke-TkK8sServerVersion([string[]]$A) { $v = Get-TkK8sServerVersion; if ($null -eq $v) { Set-TkFnFail; return '' }; return $v }
function Get-TkK8sServerMinor {
    $v = Get-TkK8sServerVersion
    if ($null -eq $v) { return $null }
    $p = $v.Split('.'); return "$($p[0]).$($p[1])"
}
function Invoke-TkK8sSkew([string[]]$A) {
    $c = Get-TkK8sClientMinor
    if ($null -eq $c) { Set-TkFnFail; return '' }
    $s = Get-TkK8sServerMinor
    if ($null -eq $s) { Set-TkFnFail; return "client $c server unknown" }
    $d = [math]::Abs([int]$c.Split('.')[1] - [int]$s.Split('.')[1])
    if ($d -gt 1) { Set-TkFnFail }
    return "client $c server $s skew $d"
}
function Invoke-TkK8sInTestedRange([string[]]$A) {
    $s = Get-TkK8sServerMinor
    if ($null -eq $s) { Set-TkFnFail; return '' }
    $range = Get-TkVer 'kubernetes' 'tested_range'
    $parts = $range.Split(' '); $lo = $parts[0]; $hi = $parts[$parts.Count - 1]
    if (-not ((Test-TkVersionGe $s $lo) -and (Test-TkVersionGe $hi $s))) { Set-TkFnFail }
    return "server $s, tested range $range"
}

# --- Configuration scripts ---------------------------------------------------------------
function Invoke-TkConfigProfiles([string[]]$A) {
    $dir = Get-TkConfigDir; $out = @()
    foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.env.example' | Sort-Object Name)) {
        $name = $f.Name -replace '\.env\.example$', ''
        if ($name -eq 'secrets') { continue }
        $state = 'example only'; if (Test-Path -LiteralPath ([IO.Path]::Combine($dir, "$name.env")) -PathType Leaf) { $state = 'initialized' }
        if ($name -ceq $global:TkS.ProfileName) { $state += ', ACTIVE' }
        $first = @([IO.File]::ReadAllLines($f.FullName))[0] -replace '^# *\S* - *', ''
        $out += ($name, $state, $first -join "`t")
    }
    return ($out -join "`n")
}
function Invoke-TkConfigShow([string[]]$A) {
    $out = @()
    foreach ($k in $global:TkS.CfgKeys) {
        $v = Get-TkCfg $k
        if ((Test-TkSecretKey $k) -and $v) { $v = '********' }
        $out += ($k, $v, (Get-TkCfgSource $k) -join "`t")
    }
    return ($out -join "`n")
}
function Invoke-TkConfigGet([string[]]$A) {
    $v = Get-TkCfg $A[0]
    if ((Test-TkSecretKey $A[0]) -and $v -and -not $global:TkOpt['show-secret']) { $v = '********' }
    return $v
}
function Invoke-TkConfigInit([string[]]$A) {
    $dir = Get-TkConfigDir; $made = 0
    foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter '*.env.example' | Sort-Object Name)) {
        $name = $f.Name -replace '\.env\.example$', ''
        if ($name -eq 'secrets') { continue }
        if ($global:TkOpt['name'] -and $name -cne $global:TkOpt['name']) { continue }
        $target = [IO.Path]::Combine($dir, "$name.env")
        if ((Test-Path -LiteralPath $target -PathType Leaf) -and -not $global:TkOpt['force']) { Write-TkErr "Kept existing $target"; continue }
        if ($global:TkOpt['dry-run']) {
            Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
            Write-TkErr "  cp $($f.FullName) $target"
            continue
        }
        Copy-Item -LiteralPath $f.FullName -Destination $target -Force
        Write-TkErr "Created $target"
        $made++
    }
    Write-TkErr "Done: $made profile file(s) created. Edit them, then run validate-config --profile NAME."
}
function Invoke-TkConfigSelect([string[]]$A) {
    $dir = Get-TkConfigDir; $name = $A[0]
    if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($dir, "$name.env"))) -and -not (Test-Path -LiteralPath ([IO.Path]::Combine($dir, "$name.env.example")))) {
        Stop-Tk $global:TkE.Config "Profile '$name' does not exist. Run list-config-profiles."
    }
    $file = [IO.Path]::Combine($dir, '.active-profile')
    if ($global:TkOpt['dry-run']) {
        Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
        Write-TkErr "  write $name to $file"
        return
    }
    Set-TkFileText $file "$name`n"
    Write-TkErr "Active profile is now '$name'. Scripts use it unless --profile or TK_PROFILE says otherwise."
}
function Invoke-TkConfigCheck([string[]]$A) {
    $v = Get-TkCfg $A[0]; $ok = $true
    switch -Regex ($A[1]) {
        '^set$' { $ok = [bool]$v; break }
        '^enum:' { $ok = $A[1].Substring(5).Split(',') -ccontains $v; break }
        '^int$' { $ok = $v -cmatch '^[0-9]+$'; break }
        '^label$' { $ok = $v -cmatch '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$'; break }
        '^host$' { $ok = $v -cmatch '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$'; break }
        '^optional-host$' { $ok = (-not $v) -or ($v -cmatch '^[A-Za-z0-9]([A-Za-z0-9.:-]*[A-Za-z0-9])?$'); break }
    }
    if (-not $ok) { Set-TkFnFail }
    return $v
}

# --- Small probes -----------------------------------------------------------------------
function Invoke-TkEnvValue([string[]]$A) { $v = [Environment]::GetEnvironmentVariable($A[0]); if (-not $v) { Set-TkFnFail; return '' }; return $v }
function Invoke-TkValue([string[]]$A) { return (Get-TkVal $A[0]) }
function Invoke-TkContextName([string[]]$A) { return (Get-TkContextName) }
function Invoke-TkServerUrl([string[]]$A) { return (Get-TkServerUrl) }
function Invoke-TkEffectiveNamespace([string[]]$A) { return (Get-TkEffectiveNamespace) }
function Invoke-TkKubeconfigFiles([string[]]$A) {
    if ($global:TkOpt['kubeconfig']) { return [string]$global:TkOpt['kubeconfig'] }
    if ($env:KUBECONFIG) { return $env:KUBECONFIG }
    return [IO.Path]::Combine([Environment]::GetFolderPath('UserProfile'), '.kube', 'config')
}
function Invoke-TkContextExists([string[]]$A) {
    $c = Get-TkContextName
    if ($c -eq 'unknown') { Set-TkFnFail; return 'no current context' }
    $a2 = @(); if ($global:TkOpt['kubeconfig']) { $a2 += "--kubeconfig=$($global:TkOpt['kubeconfig'])" }
    $r = Invoke-TkNative 'kubectl' ($a2 + @('config', 'get-contexts', $c, '-o', 'name'))
    if ($r.ExitCode -ne 0) { Set-TkFnFail }
    return (($r.StdOut + "`n" + $r.StdErr).Trim())
}

# --- Component detection ------------------------------------------------------------------
function Get-TkReadySummary([string]$Ns, [string]$Kind, [string]$Selector) {
    $tpl = '{{range .items}}{{.metadata.name}} {{if .status.numberReady}}{{.status.numberReady}}{{else}}{{or .status.readyReplicas 0}}{{end}}/{{if .status.desiredNumberScheduled}}{{.status.desiredNumberScheduled}}{{else}}{{or .spec.replicas 0}}{{end}} ready{{"\n"}}{{end}}'
    $tf = New-TkTmpFile 'rs'
    Set-TkFileText $tf $tpl
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 0 @('get', $Kind, "--namespace=$Ns", "--selector=$Selector", '-o', "go-template-file=$tf"))
    if ($r.ExitCode -ne 0) { return '' }
    return (@($r.StdOut -split "`n" | Where-Object { $_ }) -join "`n")
}
function Test-TkExists([string[]]$What) {
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 0 (@('get') + $What + @('-o', 'name')))
    return ($r.ExitCode -eq 0)
}
function Get-TkReadyLine([string]$Ns, [string]$Kind, [string]$Selector) {
    return ((Get-TkReadySummary $Ns $Kind $Selector) -replace "`n", ' ')
}
function Get-TkComponentState([string]$Name) {
    switch ($Name) {
        'istio' {
            $ns = Get-TkCfg 'ISTIO_NAMESPACE' 'istio-system'
            if (Test-TkExists @('namespace', 'aks-istio-system')) { return ("AKS-managed add-on (namespace aks-istio-system) " + (Get-TkReadyLine 'aks-istio-system' 'deployments' 'app=istiod') + ' ') }
            $o = Get-TkReadyLine $ns 'deployments' 'app=istiod'
            if ($o) { return "installed in ${ns}: $o " }
            if (Test-TkExists @('crd', 'virtualservices.networking.istio.io')) { return "CRDs present but no istiod found in $ns" }
            return 'not installed'
        }
        'keda' {
            $ns = Get-TkCfg 'KEDA_NAMESPACE' 'keda'
            $o = Get-TkReadyLine 'kube-system' 'deployments' 'app=keda-operator,kubernetes.azure.com/managedby=aks'
            if ($o) { return "AKS-managed add-on (namespace kube-system) $o " }
            $o = Get-TkReadyLine $ns 'deployments' 'app=keda-operator'
            if ($o) { return "installed in ${ns}: $o " }
            if (Test-TkExists @('crd', 'scaledobjects.keda.sh')) { return "CRDs present but no keda-operator found in $ns" }
            return 'not installed'
        }
        'keycloak' {
            $ns = Get-TkCfg 'KEYCLOAK_NAMESPACE' 'identity'
            $o = Get-TkReadyLine $ns 'statefulsets,deployments' 'app.kubernetes.io/name=keycloak'
            if ($o) { return "installed in ${ns}: $o " }
            return "not installed in $ns"
        }
        'postgresql' {
            $ns = Get-TkCfg 'POSTGRES_NAMESPACE' 'database'
            $o = Get-TkReadyLine $ns 'statefulsets' 'app.kubernetes.io/name=postgresql'
            if ($o) { return "installed in ${ns}: $o " }
            return "not installed in $ns (an external database may be in use)"
        }
        'monitoring' {
            $ns = Get-TkCfg 'MONITORING_NAMESPACE' 'monitoring'
            $o = Get-TkReadyLine 'kube-system' 'deployments' 'rsName=ama-metrics'
            if ($o) { return "Azure Monitor managed Prometheus (kube-system) $o " }
            $o = Get-TkReadyLine $ns 'statefulsets' 'app.kubernetes.io/name=prometheus'
            if ($o) { return "installed in ${ns}: $o " }
            if (Test-TkExists @('crd', 'prometheuses.monitoring.coreos.com')) { return "Prometheus Operator CRDs present but no Prometheus found in $ns" }
            return 'not installed'
        }
        'cert-manager' {
            $ns = Get-TkCfg 'CERT_MANAGER_NAMESPACE' 'cert-manager'
            $o = Get-TkReadyLine $ns 'deployments' 'app.kubernetes.io/instance=cert-manager'
            if ($o) { return "installed in ${ns}: $o " }
            return 'not installed'
        }
        'metrics-server' { if (Test-TkExists @('apiservice', 'v1beta1.metrics.k8s.io')) { return 'metrics API registered' } else { return 'not installed' } }
        'gateway-api' { if (Test-TkExists @('crd', 'gateways.gateway.networking.k8s.io')) { return 'CRDs installed' } else { return 'not installed' } }
    }
    return $null
}
function Invoke-TkComponentState([string[]]$A) {
    $s = Get-TkComponentState $A[0]
    if ($null -eq $s) { Set-TkFnFail; return "unknown component $($A[0])" }
    return $s
}
function Invoke-TkComponentInstalled([string[]]$A) {
    $s = Get-TkComponentState $A[0]
    if ($null -eq $s -or $s -cmatch '^(not installed|CRDs|Prometheus Operator CRDs)') { Set-TkFnFail }
    return [string]$s
}
function Invoke-TkComponentManaged([string[]]$A) {
    $s = Get-TkComponentState $A[0]
    if ($null -eq $s -or $s -cnotmatch '^(AKS-managed|Azure Monitor)') { Set-TkFnFail }
    return [string]$s
}

function Invoke-TkBackupKubeconfig([string[]]$A) {
    $dir = $A[0]; $stamp = Get-TkStamp; $n = 0
    [void][IO.Directory]::CreateDirectory($dir)
    foreach ($f in ((Invoke-TkKubeconfigFiles @()) -split [IO.Path]::PathSeparator)) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { Write-TkLog 'WARN' "Kubeconfig not found: $f"; continue }
        $target = [IO.Path]::Combine($dir, "kubeconfig-$([IO.Path]::GetFileName($f))-$stamp")
        if ($global:TkOpt['dry-run']) {
            Write-TkErr 'PREVIEW ONLY (this tool has no real dry run; nothing was executed):'
            Write-TkErr "  cp $f $target"
            continue
        }
        Copy-Item -LiteralPath $f -Destination $target -Force
        if ($IsLinux -or $IsMacOS) { & chmod 600 $target 2>$null }
        Write-Output $target
        $n++
    }
    Write-TkErr "Backed up $n kubeconfig file(s). They contain credentials: keep them private."
}

# --- Cluster probes -------------------------------------------------------------------------
function Invoke-TkReadySummary([string[]]$A) {
    $sel = ''; if ($A.Count -gt 2) { $sel = $A[2] }
    return (Get-TkReadySummary $A[0] $A[1] $sel)
}
function Invoke-TkReadyzFailures([string[]]$A) {
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 0 @('get', '--raw=/readyz?verbose'))
    $lines = @(($r.StdOut + "`n" + $r.StdErr) -split "`n" | Where-Object { $_ -ne '' -and $_ -cnotmatch '^\[\+\]|^readyz check passed' })
    return ($lines -join "`n")
}
function Invoke-TkSnapshotSupport([string[]]$A) {
    if (-not (Test-TkExists @('crd', 'volumesnapshots.snapshot.storage.k8s.io'))) { Set-TkFnFail; return 'not available (the VolumeSnapshot CRDs are not installed)' }
    $r = Invoke-TkNative 'kubectl' (Get-TkKubeArgs $false 0 @('get', 'volumesnapshotclasses', '-o', 'name'))
    $n = @($r.StdOut -split "`n" | Where-Object { $_ }).Count
    if ($n -gt 0) { return "available ($n VolumeSnapshotClass)" }
    Set-TkFnFail
    return 'CRDs installed but no VolumeSnapshotClass exists'
}
function Invoke-TkApiTcpCheck([string[]]$A) {
    $url = Get-TkServerUrl
    if (-not $url) { Set-TkFnFail; return 'no API server address in the kubeconfig' }
    $r = Invoke-TkNative 'curl' @('-sS', '-o', (Get-TkVal 'DEVNULL'), '-m', '10', '--insecure', '-w', '%{http_code}', "$url/version")
    if ($r.ExitCode -ne 0) { Set-TkFnFail; return (($r.StdOut + ' ' + $r.StdErr).Trim()) }
    $code = $r.StdOut.Trim()
    if ($code -eq '000') { Set-TkFnFail }
    return "HTTP $code from $url"
}

# tcp-check HOST PORT [SECONDS] : can this computer open a TCP connection?
function Invoke-TkTcpCheck([string[]]$A) {
    $TargetHost = $A[0]; $Port = ''; $Seconds = '5'
    if ($A.Count -gt 1) { $Port = $A[1] }
    if ($A.Count -gt 2 -and $A[2]) { $Seconds = $A[2] }
    if ($Port -notmatch '^[0-9]+$') { Set-TkFnFail; return "invalid port: $Port" }
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $ar = $client.BeginConnect($TargetHost, [int]$Port, $null, $null)
        if ($ar.AsyncWaitHandle.WaitOne([int]$Seconds * 1000) -and $client.Connected) {
            try { $client.EndConnect($ar) } catch { Set-TkFnFail; return "closed or unreachable (no connection within ${Seconds}s)" }
            return 'open'
        }
        Set-TkFnFail
        return "closed or unreachable (no connection within ${Seconds}s)"
    } catch {
        Set-TkFnFail
        return "closed or unreachable (no connection within ${Seconds}s)"
    } finally { $client.Close() }
}

# path-exists PATH : succeeds when the file or folder exists on this computer.
function Invoke-TkPathExists([string[]]$A) {
    if (-not ($A.Count -gt 0 -and $A[0] -and (Test-Path -LiteralPath $A[0]))) { Set-TkFnFail }
    return ''
}

# image-pinned REFERENCE : succeeds when an image reference names a fixed
# version: a digest (@sha256:...) or a tag other than "latest".
function Invoke-TkImagePinned([string[]]$A) {
    $ref = [string]$A[0]
    if ($ref -like '*@sha256:*') { return '' }
    $last = $ref.Substring($ref.LastIndexOf('/') + 1)
    if ($last -like '*:latest' -or $last -notlike '*:*') { Set-TkFnFail }
    return ''
}
