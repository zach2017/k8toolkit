# =============================================================================
# Tk.Images.ps1 - the global image list, and the image upgrade with two lanes.
#
# The image list (config\images.yaml) says which version every application
# runs. The functions here read and change that list, compare it with the
# cluster, and move requests between two versions of a service:
#
#   current lane       Deployment and Service NAME            (version in use)
#   new-version lane   Deployment and Service NAME-candidate  (version on trial)
#
# Istio VirtualServices decide which share of the requests each lane gets.
# See tk-images.sh: both files must print the same text.
# =============================================================================
$global:TkLaneSuffix = '-candidate'
$global:TkLaneChart = 'java-application'
$global:TkLaneLabel = 'tk.toolkit/image-upgrade'

# --- The image list -----------------------------------------------------------------
function Get-TkImagesFile {
    $f = [string]$global:TkOpt['image-list']
    if (-not $f) { $f = [string](Get-TkCfg 'IMAGE_LIST_FILE') }
    if (-not $f) { $f = [IO.Path]::Combine((Get-TkConfigDir), 'images.yaml') }
    return $f
}
function Invoke-TkImagesFile([string[]]$A) { $global:TkS.Rc = 0; return (Get-TkImagesFile) }
function Test-TkImagesFile {
    $f = Get-TkImagesFile
    if (-not (Test-Path -LiteralPath $f -PathType Leaf)) {
        $global:TkS.Err = "Image list not found: $f"; $global:TkS.Class = $global:TkE.Config; $global:TkS.Rc = 14
        return $false
    }
    $global:TkS.Rc = 0
    return $true
}
# images-copy FILE : write a copy of the image list to FILE and return FILE
# (see tk_images_copy).
function Invoke-TkImagesCopy([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    $dest = [string]$A[0]
    try {
        $dir = [IO.Path]::GetDirectoryName($dest)
        if ($dir) { [void][IO.Directory]::CreateDirectory($dir) }
        Copy-Item -LiteralPath (Get-TkImagesFile) -Destination $dest -Force -ErrorAction Stop
    } catch {
        $global:TkS.Err = "Cannot write a copy of the image list to $dest"; $global:TkS.Class = $global:TkE.Perm; $global:TkS.Rc = 5
        return ''
    }
    $global:TkS.Rc = 0
    return $dest
}
# images-has NAME : Rc 0 when the list has an entry NAME.
function Invoke-TkImagesHas([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    $f = Get-TkImagesFile
    if (@(Get-TkYaml2Sections $f) -ccontains $A[0]) { $global:TkS.Rc = 0; return '' }
    $global:TkS.Err = "The image list $f has no entry '$($A[0])'. Run list-images to see the entries."
    $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Rc = 6
    return ''
}
function Test-TkImagesRegistry([string]$Ref) {
    $slash = $Ref.IndexOf('/')
    if ($slash -lt 1) { return $false }
    $first = $Ref.Substring(0, $slash)
    return ($first -ceq 'localhost' -or $first.Contains('.') -or $first.Contains(':'))
}
# One value of an entry, with defaults (see tk_images_get).
function Get-TkImagesValue([string]$Name, [string]$Key) {
    $f = Get-TkImagesFile
    if ($Key -ceq 'image' -or $Key -ceq 'ref') {
        $repo = [string](Get-TkYaml2 $f $Name 'repository')
        if (-not $repo) { $repo = $Name }
        if (Test-TkImagesRegistry $repo) { $v = $repo } else { $v = [string](Invoke-TkJavaImage @($repo)) }
        if ($Key -ceq 'ref') { $v = $v + ':' + [string](Get-TkYaml2 $f $Name 'current') }
        return $v
    }
    if ($Key -ceq 'namespace') {
        $v = [string](Get-TkYaml2 $f $Name 'namespace')
        if ($v -eq '') { return [string](Get-TkCfg 'DEMO_NAMESPACE' 'demo') }
        if ($v -cmatch '^[A-Z0-9_]+$') { return [string](Get-TkCfg $v) }
        return $v
    }
    $v = [string](Get-TkYaml2 $f $Name $Key)
    if ($v -eq '') {
        if ($Key -ceq 'repository') { $v = $Name }
        elseif ($Key -ceq 'strategy') { $v = 'route' }
        elseif ($Key -ceq 'steps') { $v = '10,50,100' }
        elseif ($Key -ceq 'port') { $v = '8080' }
        elseif ($Key -ceq 'health') { $v = '8081/actuator/health/readiness' }
    }
    return $v
}
function Invoke-TkImagesGet([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    return (Get-TkImagesValue $A[0] $A[1])
}
# images-url NAME KEY [LANE] : address inside the cluster for the "health" or
# "smoke" request of an entry; LANE is current or candidate.
function Invoke-TkImagesUrl([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    $name = $A[0]; $lane = 'current'
    if ($A.Count -gt 2 -and $A[2]) { $lane = [string]$A[2] }
    $v = Get-TkImagesValue $name $A[1]
    if (-not $v) { return '' }
    $svcHost = $name
    if ($lane -ceq 'candidate') { $svcHost = $name + $global:TkLaneSuffix }
    $port = $v; $path = $v
    $slash = $v.IndexOf('/')
    if ($slash -ge 0) { $port = $v.Substring(0, $slash); $path = $v.Substring($slash + 1) }
    return ('http://' + $svcHost + '.' + (Get-TkEffectiveNamespace) + '.svc.' + (Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local') + ':' + $port + '/' + $path)
}
function Stop-TkImagesBad([string]$Name, [string]$Text) {
    Stop-Tk $global:TkE.Config ("Image list " + (Get-TkImagesFile) + ", entry '" + $Name + "': " + $Text)
}
function Test-TkImagesTag([string]$Tag) {
    if ($Tag -ceq 'latest') { return $false }
    return ($Tag -cmatch '^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$')
}
# images-use NAME : the entry must exist and be well formed. Unless
# --namespace was typed, the namespace of the entry becomes the namespace of
# this run.
function Invoke-TkImagesUse([string[]]$A) {
    $name = $A[0]
    [void](Invoke-TkImagesHas @($name))
    if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    $v = Get-TkImagesValue $name 'current'
    if (-not $v) { Stop-TkImagesBad $name "the field 'current' is missing. It holds the version in use, for example `"1.0.0`"." }
    if (-not (Test-TkImagesTag $v)) { Stop-TkImagesBad $name "current: '$v' is not a version. Use a fixed image tag such as 1.0.0 (never 'latest')." }
    $v = Get-TkImagesValue $name 'previous'
    if ($v -and -not (Test-TkImagesTag $v)) { Stop-TkImagesBad $name "previous: '$v' is not a version." }
    $v = Get-TkImagesValue $name 'repository'
    if ($v -cmatch '[^A-Za-z0-9_./:-]') { Stop-TkImagesBad $name "repository: '$v' is not an image name." }
    $v = Get-TkImagesValue $name 'strategy'
    if ($v -cne 'route' -and $v -cne 'rolling') { Stop-TkImagesBad $name "strategy: '$v' is not known. Use route or rolling." }
    $v = Get-TkImagesValue $name 'steps'
    if ($v -cnotmatch '^[0-9]+(,[0-9]+)*$') { Stop-TkImagesBad $name "steps: '$v' must be numbers from 1 to 100 with commas between them, for example `"10,50,100`"." }
    foreach ($step in $v.Split(',')) {
        if ($step.Length -gt 3 -or [int]$step -lt 1 -or [int]$step -gt 100) { Stop-TkImagesBad $name "steps: $step is not between 1 and 100." }
    }
    $v = Get-TkImagesValue $name 'port'
    if ($v -cnotmatch '^[0-9]+$') { Stop-TkImagesBad $name "port: '$v' is not a port number." }
    foreach ($key in 'health', 'smoke') {
        $v = Get-TkImagesValue $name $key
        if ($v -eq '') { continue }
        if ($v -cnotmatch '^[0-9].*/') { Stop-TkImagesBad $name "${key}: '$v' must look like PORT/PATH, for example 8080/api/hello." }
        if ($v -cmatch '[^A-Za-z0-9_./?=&%~-]') { Stop-TkImagesBad $name "${key}: '$v' has characters that are not allowed in an address." }
        if ($v.Substring(0, $v.IndexOf('/')) -cnotmatch '^[0-9]+$') { Stop-TkImagesBad $name "${key}: '$v' must look like PORT/PATH, for example 8080/api/hello." }
    }
    $v = Get-TkImagesValue $name 'namespace'
    if ($v -cnotmatch '^[a-z0-9]([a-z0-9-]*[a-z0-9])?$') { Stop-TkImagesBad $name "namespace: '$v' is not a namespace (or the profile setting it names is empty)." }
    if (-not (Test-TkWasSet 'namespace')) { $global:TkOpt['namespace'] = $v }
}
# images-set NAME KEY VALUE : change one value of an entry in the image list.
# Every other line of the file stays as it is. With --dry-run nothing is written.
function Invoke-TkImagesSet([string[]]$A) {
    $name = $A[0]; $key = [string]$A[1]; $value = ''
    if ($A.Count -gt 2) { $value = [string]$A[2] }
    [void](Invoke-TkImagesHas @($name))
    if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    if ($key -cnotmatch '^[a-z0-9-]+$') { Stop-Tk $global:TkE.Args "Not a field name of the image list: '$key'." }
    if ($value -cmatch '[^A-Za-z0-9_./:,@+-]') { Stop-Tk $global:TkE.Args "The value '$value' has characters that are not allowed in the image list (letters, digits and . _ - / : , @ + only)." }
    $f = Get-TkImagesFile
    $old = [string](Get-TkYaml2 $f $name $key)
    if ($old -ceq $value) {
        Write-TkErr ("Image list: " + $name + "." + $key + " is `"" + $value + "`" already.")
        return
    }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr ("PREVIEW ONLY: would set " + $name + "." + $key + " = `"" + $value + "`" (now `"" + $old + "`") in " + $f + ". Nothing was written.")
        return
    }
    $text = ''
    try {
        $text = [IO.File]::ReadAllText($f)
        $fs = [IO.File]::Open($f, [IO.FileMode]::Open, [IO.FileAccess]::Write); $fs.Close()
    } catch { Stop-Tk $global:TkE.Perm "The image list $f cannot be written." }
    $parts = @($text -split "`n")
    $endsNl = $text.EndsWith("`n")
    if ($endsNl -and $parts.Count -gt 0) { if ($parts.Count -eq 1) { $parts = @() } else { $parts = @($parts[0..($parts.Count - 2)]) } }
    $cur = ''; $hit = -1; $last = -1
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $t = $parts[$i].TrimEnd("`r")
        if ($t -cmatch '^([A-Za-z0-9_.-]+):[ \t]*(#.*)?$') { $cur = $Matches[1]; continue }
        if ($cur -ceq $name -and $t -cmatch '^[ \t]+([A-Za-z0-9_.-]+):') {
            $last = $i
            if ($Matches[1] -ceq $key -and $hit -lt 0) { $hit = $i }
        }
    }
    $out = New-Object System.Collections.ArrayList
    $added = '  ' + $key + ': "' + $value + '"'
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $cr = ''; $t = $parts[$i]
        if ($t.EndsWith("`r")) { $cr = "`r"; $t = $t.Substring(0, $t.Length - 1) }
        if ($hit -ge 0 -and $i -eq $hit) {
            $ind = $t.Substring(0, $t.Length - $t.TrimStart(' ', "`t").Length)
            $rest = $t -creplace '^[^:]*:[ \t]*', ''
            $tail = ''
            if ($rest.StartsWith('"')) { $rest = $rest.Substring(1); $q = $rest.IndexOf('"'); if ($q -ge 0) { $tail = $rest.Substring($q + 1) } }
            elseif ($rest.StartsWith("'")) { $rest = $rest.Substring(1); $q = $rest.IndexOf("'"); if ($q -ge 0) { $tail = $rest.Substring($q + 1) } }
            else { $m = [regex]::Match($rest, '[ \t]+#.*$'); if ($m.Success) { $tail = $rest.Substring($m.Index) } }
            [void]$out.Add($ind + $key + ': "' + $value + '"' + $tail + $cr)
            continue
        }
        [void]$out.Add($t + $cr)
        if ($hit -lt 0 -and $last -ge 0 -and $i -eq $last) { [void]$out.Add($added + $cr) }
        if ($hit -lt 0 -and $last -lt 0 -and $t -cmatch '^([A-Za-z0-9_.-]+):[ \t]*(#.*)?$' -and $Matches[1] -ceq $name) { [void]$out.Add($added + $cr) }
    }
    $new = ($out -join "`n")
    if ($out.Count -gt 0) { $new += "`n" }
    # Write a complete new file next to the list, then swap it in one step.
    try {
        Copy-Item -LiteralPath $f -Destination ($f + '.new') -Force -ErrorAction Stop
        Set-TkFileText ($f + '.new') $new
        Move-Item -LiteralPath ($f + '.new') -Destination $f -Force -ErrorAction Stop
    } catch {
        Remove-Item -LiteralPath ($f + '.new') -Force -ErrorAction SilentlyContinue
        Stop-Tk $global:TkE.Perm "The image list $f cannot be written."
    }
    Write-TkErr ("Image list: " + $name + "." + $key + " = `"" + $value + "`" (was `"" + $old + "`")")
}
function Get-TkDash([string]$Text) { if ($Text) { return $Text } return '-' }
# A field of a template row starts with a two-character mark such as "p:" so
# that an empty value still leaves a field. This returns what follows the mark.
function Get-TkAfterMark([string]$Field) { if ($Field.Length -gt 2) { return $Field.Substring(2) } return '' }
# "IMAGE", "VERSION" of repository[:tag][@digest].
function Get-TkImageSplit([string]$Ref) {
    $r = $Ref; $ver = ''
    $at = $r.IndexOf('@')
    if ($at -ge 0) { $ver = $r.Substring($at); $r = $r.Substring(0, $at) }
    $last = $r.Substring($r.LastIndexOf('/') + 1)
    if ($last.Contains(':')) { $ver = $last.Substring($last.LastIndexOf(':') + 1); $r = $r.Substring(0, $r.LastIndexOf(':')) }
    elseif ($ver.StartsWith('@')) { $ver = $ver.Substring(1) }
    return @($r, (Get-TkDash $ver))
}
# The script that upgrades a platform component (see tk__upgrade_script).
function Get-TkUpgradeScript([string]$Name) {
    $a = ''; $b = ''; $c = ''; $d = ''
    foreach ($line in [IO.File]::ReadAllLines([IO.Path]::Combine($global:TkCommonDir, 'script-map.tsv'))) {
        $s = $line.Split("`t")[0]
        if ($s -ceq "upgrade-$Name") { $a = $s }
        if ($s -ceq "install-$Name") { $b = $s }
        if ($c -eq '' -and $s.StartsWith("upgrade-$Name-", [StringComparison]::Ordinal)) { $c = $s }
        if ($d -eq '' -and $s.StartsWith("install-$Name-", [StringComparison]::Ordinal)) { $d = $s }
    }
    foreach ($r in $a, $b, $c, $d) { if ($r -ne '') { return $r } }
    return '-'
}
# images-rows [KIND] : the global image list (see tk_images_rows).
function Invoke-TkImagesRows([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    $want = ''
    if ($A -and $A.Count -gt 0) { $want = [string]$A[0] }
    $rows = New-Object System.Collections.ArrayList
    $f = Get-TkImagesFile
    $where = 'config/images.yaml'
    if ($f -cne [IO.Path]::Combine((Get-TkConfigDir), 'images.yaml')) { $where = $f }
    foreach ($name in @(Get-TkYaml2Sections $f)) {
        if (-not $name) { continue }
        [void]$rows.Add((@($name, 'application', (Get-TkImagesValue $name 'image'), (Get-TkDash (Get-TkImagesValue $name 'current')),
                    (Get-TkDash (Get-TkImagesValue $name 'previous')), $where, 'upgrade-image') -join "`t"))
    }
    $seen = New-Object System.Collections.Hashtable ([StringComparer]::Ordinal)
    foreach ($line in @(Get-TkVersionsRows 'images')) {
        $c = $line.Split("`t")
        if ($c.Count -lt 2 -or -not $c[1]) { continue }
        $who = $c[0]; $ref = $c[1]
        if ($who -ceq 'kind' -or $who -ceq 'java') { continue }
        if ($seen.ContainsKey($ref)) { continue }
        $seen[$ref] = $true
        if ($who -ceq 'java_build' -or $who -ceq 'java_runtime') { $kind = 'base' }
        elseif ($who -ceq 'curl' -or $who -ceq 'busybox' -or $who -ceq 'netshoot' -or $who -ceq 'registry') { $kind = 'helper' }
        else { $kind = 'platform' }
        $name = $who.Replace('_', '-')
        $up = '-'
        if ($kind -ceq 'platform') { $up = Get-TkUpgradeScript $name }
        $split = Get-TkImageSplit $ref
        [void]$rows.Add((@($name, $kind, $split[0], $split[1], '-', 'config/versions.yaml', $up) -join "`t"))
    }
    foreach ($line in @(Get-TkVersionsRows 'charts')) {
        $c = $line.Split("`t")
        if ($c.Count -lt 4 -or -not $c[1]) { continue }
        $name = $c[0].Replace('_', '-')
        [void]$rows.Add((@($name, 'chart', ('chart ' + $c[3] + '/' + $c[1]), $c[2], '-', 'config/versions.yaml', (Get-TkUpgradeScript $name)) -join "`t"))
    }
    $global:TkS.Rc = 0
    if ($want) { return (@($rows | Where-Object { $_.Split("`t")[1] -ceq $want }) -join "`n") }
    return ($rows -join "`n")
}

# --- Images in the cluster ----------------------------------------------------------
$global:TkTplPodImages = '{{range .items}}{{$ns := .metadata.namespace}}{{$o := printf "Pod/%s" .metadata.name}}{{range .metadata.ownerReferences}}{{if .controller}}{{if ne .kind "Node"}}{{$o = printf "%s/%s" .kind .name}}{{end}}{{end}}{{end}}{{$h := ""}}{{if .metadata.labels}}{{$h = index .metadata.labels "pod-template-hash"}}{{end}}{{range .spec.initContainers}}{{$ns}}{{"\t"}}{{$o}}{{"\t"}}{{.name}}{{"\t"}}{{.image}}{{"\t"}}h:{{$h}}{{"\n"}}{{end}}{{range .spec.containers}}{{$ns}}{{"\t"}}{{$o}}{{"\t"}}{{.name}}{{"\t"}}{{.image}}{{"\t"}}h:{{$h}}{{"\n"}}{{end}}{{end}}'
# images-running [NAMESPACE] : every image that pods run, per workload.
function Invoke-TkImagesRunning([string[]]$A) {
    $ns = ''
    if ($A -and $A.Count -gt 0) { $ns = [string]$A[0] }
    $scope = '--all-namespaces'
    if ($ns) { $scope = "--namespace=$ns" }
    $rows = Get-TkTplRows $global:TkTplPodImages @('pods', $scope)
    if ($null -eq $rows) { return '' }
    $count = New-Object System.Collections.Hashtable ([StringComparer]::Ordinal)
    foreach ($line in $rows) {
        $c = $line.Split("`t")
        if ($c.Count -lt 5) { continue }
        $slash = $c[1].IndexOf('/')
        if ($slash -lt 1) { continue }
        $kind = $c[1].Substring(0, $slash).ToLowerInvariant(); $name = $c[1].Substring($slash + 1)
        $hash = Get-TkAfterMark $c[4]
        if ($kind -ceq 'replicaset' -and $hash -ne '' -and $hash -cne '<no value>' -and $name.Length -gt ($hash.Length + 1) -and $name.EndsWith('-' + $hash, [StringComparison]::Ordinal)) {
            $kind = 'deployment'; $name = $name.Substring(0, $name.Length - $hash.Length - 1)
        }
        $key = @($c[0], ($kind + '/' + $name), $c[2], $c[3]) -join "`t"
        if ($count.ContainsKey($key)) { $count[$key] = [int]$count[$key] + 1 } else { $count[$key] = 1 }
    }
    $out = @()
    foreach ($k in $count.Keys) { $out += ($k + "`t" + [string]$count[$k]) }
    $global:TkS.Rc = 0
    return ((Get-TkOrdinalSorted $out) -join "`n")
}
$global:TkTplDeployImages = '{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{range $i, $c := .spec.template.spec.containers}}{{if eq $i 0}}{{$c.image}}{{end}}{{end}}{{"\n"}}{{end}}'
# Image name without registry, tag and digest (see norm() in tk-images.sh).
function Get-TkImageNorm([string]$Ref, [string]$Reg) {
    $r = $Ref
    $at = $r.IndexOf('@')
    if ($at -ge 0) { $r = $r.Substring(0, $at) }
    if ($Reg -ne '' -and $r.StartsWith($Reg + '/', [StringComparison]::Ordinal)) { $r = $r.Substring($Reg.Length + 1) }
    else {
        $s = $r.IndexOf('/')
        if ($s -gt 0) {
            $first = $r.Substring(0, $s)
            if ($first -ceq 'localhost' -or $first -cmatch '[.:]') { $r = $r.Substring($s + 1) }
        }
    }
    $last = $r.Substring($r.LastIndexOf('/') + 1)
    $c = $last.IndexOf(':')
    if ($c -ge 0) { $r = $r.Substring(0, $r.Length - $last.Length + $c) }
    if ($r.StartsWith('library/', [StringComparison]::Ordinal)) { $r = $r.Substring(8) }
    return $r
}
function Get-TkImageTag([string]$Ref) {
    $r = $Ref
    $at = $r.IndexOf('@')
    if ($at -ge 0) { $r = $r.Substring(0, $at) }
    $last = $r.Substring($r.LastIndexOf('/') + 1)
    $c = $last.IndexOf(':')
    if ($c -ge 0) { return $last.Substring($c + 1) }
    return ''
}
# images-compare [NAMESPACE] : the image list next to what runs (see tk_images_compare).
function Invoke-TkImagesCompare([string[]]$A) {
    if (-not (Test-TkImagesFile)) { return '' }
    $only = ''
    if ($A -and $A.Count -gt 0) { $only = [string]$A[0] }
    $scope = '--all-namespaces'
    if ($only) { $scope = "--namespace=$only" }
    $deps = Get-TkTplRows $global:TkTplDeployImages @('deployments', $scope)
    if ($null -eq $deps) { return '' }
    $runText = Invoke-TkImagesRunning @($only)
    if ($global:TkS.Rc -ne 0) { return '' }
    $dep = New-Object System.Collections.Hashtable ([StringComparer]::Ordinal)
    foreach ($line in $deps) {
        $c = $line.Split("`t")
        if ($c.Count -lt 2) { continue }
        $img = ''
        if ($c.Count -gt 2) { $img = $c[2] }
        $dep[$c[0] + "`t" + $c[1]] = $img
    }
    $rns = @(); $rimg = @()
    foreach ($line in @($runText -split "`n")) {
        if ($line -eq '') { continue }
        $c = $line.Split("`t")
        if ($c.Count -lt 4) { continue }
        $rns += $c[0]; $rimg += $c[3]
    }
    $reg = [string](Get-TkCfg 'REGISTRY_HOST')
    if ($reg.EndsWith('/')) { $reg = $reg.Substring(0, $reg.Length - 1) }
    $out = New-Object System.Collections.ArrayList
    $f = Get-TkImagesFile
    foreach ($name in @(Get-TkYaml2Sections $f)) {
        if (-not $name) { continue }
        $ns = Get-TkImagesValue $name 'namespace'
        if ($only -and $ns -cne $only) { continue }
        $ref = Get-TkImagesValue $name 'ref'
        $run = ''; $cand = ''
        if ($dep.ContainsKey($ns + "`t" + $name)) { $run = [string]$dep[$ns + "`t" + $name] }
        if ($dep.ContainsKey($ns + "`t" + $name + $global:TkLaneSuffix)) { $cand = [string]$dep[$ns + "`t" + $name + $global:TkLaneSuffix] }
        if ($cand -ne '') { $state = 'UPGRADE IN PROGRESS (' + (Get-TkImageTag $cand) + ')' }
        elseif ($run -eq '') { $state = 'NOT DEPLOYED' }
        elseif ((Get-TkImageNorm $run $reg) -ceq (Get-TkImageNorm $ref $reg) -and (Get-TkImageTag $run) -ceq (Get-TkImageTag $ref)) { $state = 'SAME' }
        else { $state = 'DIFFERENT' }
        [void]$out.Add((@($name, $ns, $ref, (Get-TkDash $run), $state) -join "`t"))
    }
    foreach ($row in @((Invoke-TkImagesRows @()) -split "`n")) {
        $c = $row.Split("`t")
        if ($c.Count -lt 4) { continue }
        if ($c[1] -cne 'platform' -and $c[1] -cne 'helper') { continue }
        $pin = $c[2] + ':' + $c[3]
        $found = $false
        $seen = New-Object System.Collections.Hashtable ([StringComparer]::Ordinal)
        for ($i = 0; $i -lt $rimg.Count; $i++) {
            if ((Get-TkImageNorm $rimg[$i] $reg) -cne (Get-TkImageNorm $pin $reg)) { continue }
            $key = $rns[$i] + "`t" + $rimg[$i]
            if ($seen.ContainsKey($key)) { continue }
            $seen[$key] = $true; $found = $true
            $tag = Get-TkImageTag $rimg[$i]
            if ($tag -eq '') { $state = 'CANNOT COMPARE (no tag)' }
            elseif ($tag -ceq (Get-TkImageTag $pin)) { $state = 'SAME' }
            else { $state = 'DIFFERENT' }
            [void]$out.Add((@($c[0], $rns[$i], $pin, $rimg[$i], $state) -join "`t"))
        }
        if (-not $found) { [void]$out.Add((@($c[0], '-', $pin, '-', 'NOT RUNNING') -join "`t")) }
    }
    $global:TkS.Rc = 0
    return ($out -join "`n")
}

# --- Two lanes: routes and weights --------------------------------------------------
$global:TkTplLaneRoutes = '{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{$own := ""}}{{if .metadata.labels}}{{$own = index .metadata.labels "tk.toolkit/image-upgrade"}}{{end}}{{$g := ""}}{{range .spec.gateways}}{{$g = printf "%s%s," $g .}}{{end}}{{$hs := ""}}{{range .spec.hosts}}{{$hs = printf "%s%s," $hs .}}{{end}}{{range $i, $h := .spec.http}}{{range $h.route}}{{$rk := ""}}{{range $k, $v := .}}{{$rk = printf "%s%s," $rk $k}}{{end}}{{$dk := ""}}{{range $k, $v := .destination}}{{$dk = printf "%s%s," $dk $k}}{{end}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{$i}}{{"\t"}}g:{{$g}}{{"\t"}}h:{{$hs}}{{"\t"}}{{.destination.host}}{{"\t"}}p:{{if .destination.port}}{{.destination.port.number}}{{end}}{{"\t"}}w:{{.weight}}{{"\t"}}{{$rk}}{{"\t"}}{{$dk}}{{"\t"}}o:{{$own}}{{"\n"}}{{end}}{{end}}{{end}}'
function Get-TkLaneRole([string]$H, [string]$Vns, [string]$Svc, [string]$Cand, [string]$Ns, [string]$Dom) {
    if ($Vns -ceq $Ns -and $H -ceq $Svc) { return 's' }
    if ($Vns -ceq $Ns -and $H -ceq $Cand) { return 'c' }
    if ($H -ceq ($Svc + '.' + $Ns) -or $H -ceq ($Svc + '.' + $Ns + '.svc') -or $H -ceq ($Svc + '.' + $Ns + '.svc.' + $Dom)) { return 's' }
    if ($H -ceq ($Cand + '.' + $Ns) -or $H -ceq ($Cand + '.' + $Ns + '.svc') -or $H -ceq ($Cand + '.' + $Ns + '.svc.' + $Dom)) { return 'c' }
    return 'o'
}
# Every HTTP route that sends requests to the service or to its new-version
# lane (see tk__lane_rows for the twelve columns). $null when kubectl failed.
function Get-TkLaneRows([string]$Svc) {
    $ns = Get-TkEffectiveNamespace; $dom = [string](Get-TkCfg 'CLUSTER_DNS_DOMAIN' 'cluster.local')
    $cand = $Svc + $global:TkLaneSuffix
    $raw = Get-TkTplRows $global:TkTplLaneRoutes @('virtualservices.networking.istio.io', '--all-namespaces')
    if ($null -eq $raw) {
        # An account that may only work in the namespace of the service still
        # gets the routes of that namespace, and is told so (see tk__lane_rows).
        if ($global:TkS.Class -ne $global:TkE.Perm) { return $null }
        $raw = Get-TkTplRows $global:TkTplLaneRoutes @('virtualservices.networking.istio.io', "--namespace=$ns")
        if ($null -eq $raw) { return $null }
        if (-not $global:TkS.LaneScopeTold) {
            $global:TkS.LaneScopeTold = $true
            Invoke-TkWarn @("Your account may not read VirtualServices in all namespaces. Only routes in namespace $ns are looked at; routes in other namespaces keep sending their requests to the main lane.")
        }
    }
    $items = New-Object System.Collections.Specialized.OrderedDictionary
    foreach ($line in $raw) {
        $c = $line.Split("`t")
        if ($c.Count -lt 11) { continue }
        $key = $c[0] + "`t" + $c[1] + "`t" + $c[2]
        if (-not $items.Contains($key)) {
            $items[$key] = @{ gw = ''; hosts = ''; vns = ''; own = 'no'; hasS = $false; hasC = $false; sh = ''; sp = ''; sw = ''; ch = ''; cp = ''; cw = ''; other = 0; custom = $false }
        }
        $e = $items[$key]
        $port = Get-TkAfterMark $c[6]; $w = Get-TkAfterMark $c[7]
        if ($w -cnotmatch '^[0-9]+$') { $w = '' }
        $e.gw = Get-TkAfterMark $c[3]; $e.hosts = Get-TkAfterMark $c[4]; $e.vns = $c[0]
        if ((Get-TkAfterMark $c[10]) -ceq 'route') { $e.own = 'yes' } else { $e.own = 'no' }
        $r = Get-TkLaneRole $c[5] $c[0] $Svc $cand $ns $dom
        if ($r -ceq 's') { $e.hasS = $true; $e.sh = $c[5]; $e.sp = $port; $e.sw = $w }
        elseif ($r -ceq 'c') { $e.hasC = $true; $e.ch = $c[5]; $e.cp = $port; $e.cw = $w }
        else { $e.other = $e.other + 1 }
        if ($c[8] -cne 'destination,' -and $c[8] -cne 'destination,weight,') { $e.custom = $true }
        if ($c[9] -cne 'host,' -and $c[9] -cne 'host,port,') { $e.custom = $true }
    }
    $rows = New-Object System.Collections.ArrayList
    foreach ($key in $items.Keys) {
        $e = $items[$key]
        if (-not $e.hasS -and -not $e.hasC) { continue }
        $kind = 'simple'
        if ($e.other -gt 0 -or $e.custom) { $kind = 'custom' }
        $laneHost = $e.sh; $port = $e.sp
        if ($laneHost -eq '') { $laneHost = $Svc + $e.ch.Substring($cand.Length); $port = $e.cp }
        if (-not $e.hasC) {
            $cw = '0'; $lanes = 'current'
            if ($e.sw -eq '') { $sw = '100' } else { $sw = $e.sw }
        } else {
            if ($e.cw -eq '') { $cw = '100' } else { $cw = $e.cw }
            if ($e.hasS) {
                $lanes = 'both'
                if ($e.sw -eq '') { $sw = [string](100 - [int]$cw) } else { $sw = $e.sw }
            } else { $sw = '0'; $lanes = 'candidate' }
        }
        $g = $e.gw
        $mesh = ($g -eq '' -or (',' + $g).Contains(',mesh,'))
        $bind = 'mesh'
        if ($g -ne '') { $bind = $g.Substring(0, $g.Length - 1) }
        $covers = 'no'
        if ($mesh) {
            foreach ($hh in $e.hosts.Split(',')) { if ($hh -ne '' -and (Get-TkLaneRole $hh $e.vns $Svc $cand $ns $dom) -ceq 's') { $covers = 'yes' } }
        }
        if ($port -eq '') { $port = '-' }
        $k = $key.Split("`t")
        [void]$rows.Add(@($k[0], $k[1], $k[2], $bind, $laneHost, $port, $sw, $cw, $kind, $covers, $lanes, $e.own))
    }
    $global:TkS.Rc = 0
    return ,@($rows)
}
# lane-routes SERVICE : the routes to a service, for people.
function Invoke-TkLaneRoutes([string[]]$A) {
    $rows = Get-TkLaneRows $A[0]
    if ($null -eq $rows) { return '' }
    $out = @()
    foreach ($r in $rows) {
        $who = 'you (not a plain route)'; $main = '-'; $new = '-'
        if ($r[8] -ceq 'simple') {
            $main = $r[6]; $new = $r[7]
            if ($r[11] -ceq 'yes') { $who = 'toolkit (written for this upgrade)' } else { $who = 'toolkit' }
        }
        $out += (@(($r[0] + '/' + $r[1]), $r[2], $r[3], $main, $new, $who) -join "`t")
    }
    return ($out -join "`n")
}
# lane-weight SERVICE : the share of requests the new version gets, or "mixed".
function Invoke-TkLaneWeight([string[]]$A) {
    $rows = Get-TkLaneRows $A[0]
    if ($null -eq $rows) { return '' }
    return (Get-TkLaneShare $rows)
}
# The same, from rows that Get-TkLaneRows returned.
function Get-TkLaneShare($Rows) {
    $seen = @()
    foreach ($r in $Rows) { if ($r[8] -ceq 'simple' -and $seen -cnotcontains $r[7]) { $seen += $r[7] } }
    if ($seen.Count -eq 0) { return '0' }
    if ($seen.Count -eq 1) { return [string]$seen[0] }
    return 'mixed'
}
$global:TkTplHttpPorts = '{{range .spec.ports}}{{.port}}{{"\t"}}n:{{.name}}{{"\t"}}a:{{if .appProtocol}}{{.appProtocol}}{{end}}{{"\n"}}{{end}}'
function Get-TkLaneHttpPorts([string]$Svc) {
    $rows = Get-TkTplRows $global:TkTplHttpPorts @('service', $Svc, ('--namespace=' + (Get-TkEffectiveNamespace)))
    if ($null -eq $rows) { return $null }
    $ports = @()
    foreach ($line in $rows) {
        $c = $line.Split("`t")
        if ($c.Count -lt 3) { continue }
        $n = Get-TkAfterMark $c[1]; $a = Get-TkAfterMark $c[2]
        if ($n -cmatch '^(http|http2|grpc|grpc-web)(-.*)?$' -or $a -cmatch '^(http|http2|grpc|grpc-web|kubernetes\.io/h2c)$') { $ports += $c[0] }
    }
    return ,@($ports)
}
# Write the share on every route. Returns $false on a failure (details in
# $TkS.Rc, .Err, .Class); never stops the script. See tk__lane_apply.
function Invoke-TkLaneApplyCore([string]$Svc, [int]$W) {
    $ns = Get-TkEffectiveNamespace; $rest = 100 - $W; $cand = $Svc + $global:TkLaneSuffix
    $global:TkS.LaneChanged = 0; $global:TkS.LaneSkipped = 0
    $dry = @()
    if ($global:TkOpt['dry-run']) { $dry = @('--dry-run=server') }
    $rows = Get-TkLaneRows $Svc
    if ($null -eq $rows) {
        if ($global:TkS.Err -cmatch "doesn't have a resource type|no matches for kind") {
            $global:TkS.Err = "This cluster has no Istio VirtualServices, so requests cannot be moved between two versions. Install Istio first (install-istio-base, install-istiod), or use the strategy 'rolling' for this service in the image list."
            $global:TkS.Class = $global:TkE.Unsupported
        }
        return $false
    }
    if ($W -gt 0) {
        [void](Invoke-TkKube $true 0 $false @('get', 'service', $cand, '-o', 'name'))
        if ($global:TkS.Rc -ne 0) {
            if ($global:TkS.Err -cmatch 'NotFound|not found') {
                $global:TkS.Err = "The new version of $Svc is not deployed in namespace $ns (there is no Service $cand). Run start-image-upgrade first."
                $global:TkS.Class = $global:TkE.NotFound
            }
            return $false
        }
    }
    $covered = $false; $mine = $false
    foreach ($r in $rows) {
        $vns = $r[0]; $vs = $r[1]; $idx = $r[2]; $bind = $r[3]; $laneHost = $r[4]; $port = $r[5]; $sw = $r[6]; $cw = $r[7]; $kind = $r[8]; $lanes = $r[10]
        if ($r[9] -ceq 'yes') { $covered = $true }
        if ($kind -cne 'simple') {
            Invoke-TkWarn @("VirtualService $vns/$vs, route ${idx}: not changed. It is not a plain route (it has other destinations, subsets or settings per destination). Set its weights by hand.")
            $global:TkS.LaneSkipped = $global:TkS.LaneSkipped + 1
            continue
        }
        if ($W -eq 0 -and $r[11] -ceq 'yes') { $mine = $true; continue }
        if ($W -eq 0 -and $lanes -ceq 'current') { continue }
        if ($W -gt 0 -and $lanes -ceq 'both' -and $cw -ceq [string]$W -and $sw -ceq [string]$rest) { continue }
        $chost = $cand + $laneHost.Substring($Svc.Length)
        $portj = ''
        if ($port -cne '-') { $portj = ',"port":{"number":' + $port + '}' }
        $pf = New-TkTmpFile 'lanepatch'
        if ($W -eq 0) {
            $json = '[{"op":"replace","path":"/spec/http/' + $idx + '/route","value":[{"destination":{"host":"' + $laneHost + '"' + $portj + '}}]}]'
        } else {
            $json = '[{"op":"replace","path":"/spec/http/' + $idx + '/route","value":[{"destination":{"host":"' + $laneHost + '"' + $portj + '},"weight":' + $rest + '},{"destination":{"host":"' + $chost + '"' + $portj + '},"weight":' + $W + '}]}]'
        }
        Set-TkFileText $pf ($json + "`n")
        [void](Invoke-TkKube $false 0 $false (@('patch', 'virtualservices.networking.istio.io', $vs, "--namespace=$vns", '--type=json', "--patch-file=$pf") + $dry))
        if ($global:TkS.Rc -ne 0) { return $false }
        Write-TkErr "  $vns/$vs, route $idx (${bind}): main lane ${rest}%, new lane ${W}%"
        $global:TkS.LaneChanged = $global:TkS.LaneChanged + 1
    }
    if ($W -gt 0 -and -not $covered) {
        $ports = Get-TkLaneHttpPorts $Svc
        if ($null -eq $ports) { return $false }
        if ($ports.Count -eq 0) {
            Invoke-TkWarn @("Service $Svc has no port named http, http2 or grpc, so no route for callers inside the mesh was written. Callers inside the mesh keep using the main lane.")
        } else {
            $mf = (New-TkTmpFile 'lanevs') + '.yaml'
            $y = New-Object System.Collections.ArrayList
            [void]$y.Add('apiVersion: networking.istio.io/v1'); [void]$y.Add('kind: VirtualService'); [void]$y.Add('metadata:')
            [void]$y.Add("  name: $Svc-lanes"); [void]$y.Add("  namespace: $ns"); [void]$y.Add('  labels:')
            [void]$y.Add('    app.kubernetes.io/managed-by: k8s-platform-toolkit'); [void]$y.Add("    app.kubernetes.io/name: $Svc")
            [void]$y.Add('    ' + $global:TkLaneLabel + ': route')
            [void]$y.Add('spec:'); [void]$y.Add('  hosts:'); [void]$y.Add("    - $Svc"); [void]$y.Add('  gateways:'); [void]$y.Add('    - mesh'); [void]$y.Add('  http:')
            foreach ($p in $ports) {
                [void]$y.Add("    - name: lanes-$p"); [void]$y.Add('      match:'); [void]$y.Add("        - port: $p"); [void]$y.Add('      route:')
                [void]$y.Add('        - destination:'); [void]$y.Add("            host: $Svc"); [void]$y.Add('            port:'); [void]$y.Add("              number: $p"); [void]$y.Add("          weight: $rest")
                [void]$y.Add('        - destination:'); [void]$y.Add("            host: $cand"); [void]$y.Add('            port:'); [void]$y.Add("              number: $p"); [void]$y.Add("          weight: $W")
            }
            Set-TkFileText $mf (($y -join "`n") + "`n")
            [void](Invoke-TkKube $false 0 $false (@('apply', '-f', $mf, '--field-manager=k8s-platform-toolkit') + $dry))
            if ($global:TkS.Rc -ne 0) { return $false }
            Write-TkErr "  $ns/$Svc-lanes (mesh): main lane ${rest}%, new lane ${W}% - a route for callers inside the mesh, written for this upgrade"
            $global:TkS.LaneChanged = $global:TkS.LaneChanged + 1
        }
    }
    if ($W -eq 0 -and $mine) {
        [void](Invoke-TkKube $true 0 $false (@('delete', 'virtualservices.networking.istio.io', ('--selector=' + $global:TkLaneLabel + '=route,app.kubernetes.io/name=' + $Svc), '--ignore-not-found') + $dry))
        if ($global:TkS.Rc -ne 0) { return $false }
        Write-TkErr "  $ns/$Svc-lanes (mesh): removed - callers inside the mesh use the Service $Svc directly again"
        $global:TkS.LaneChanged = $global:TkS.LaneChanged + 1
    }
    $global:TkS.Rc = 0
    return $true
}
function Assert-TkLanePercent([string]$Text) {
    if ($Text -cnotmatch '^[0-9]+$' -or $Text.Length -gt 3 -or [int]$Text -gt 100) { Stop-Tk $global:TkE.Args "The share must be a whole number from 0 to 100, not '$Text'." }
}
function Write-TkLaneSummary([string]$Svc, [string]$W) {
    if ($global:TkS.LaneChanged -eq 0 -and [int]$W -eq 0) { Write-TkErr "No route has to be changed: every request for $Svc goes to the main lane already." }
    elseif ($global:TkS.LaneChanged -eq 0) { Write-TkErr "No route has to be changed: ${W}% of the requests for $Svc go to the new lane already." }
    elseif ($global:TkOpt['dry-run']) { Write-TkErr "DRY RUN: the API server checked $($global:TkS.LaneChanged) route change(s). Nothing was changed." }
    elseif ([int]$W -eq 0) { Write-TkErr "Done: $($global:TkS.LaneChanged) route(s) put back. Every request for $Svc goes to the main lane again." }
    else { Write-TkErr "Done: $($global:TkS.LaneChanged) route(s) changed. ${W}% of the requests for $Svc go to the new lane." }
    if ($global:TkS.LaneSkipped -ne 0) { Write-TkErr "$($global:TkS.LaneSkipped) route(s) were left alone (see the warnings above)." }
}
function Stop-TkLaneFail([string]$Svc) {
    if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
    $cls = [int]$global:TkS.Class
    if ($cls -eq $global:TkE.Unsupported -or $cls -eq $global:TkE.NotFound) { exit $cls }
    Write-TkKubeHint $cls
    if ([int]$global:TkS.LaneChanged -eq 0) { Write-TkErr 'No route was changed.' }
    else { Write-TkErr "HINT: $($global:TkS.LaneChanged) route(s) were changed before the failure. Put all of them back with: rollback-image-upgrade --name $Svc" }
    exit $cls
}
$global:TkTplDeployReady = '{{.spec.replicas}}{{"\t"}}{{if .status.readyReplicas}}{{.status.readyReplicas}}{{else}}0{{end}}'
# How many pods a lane wants and how many are Ready: @{ Found; Want; Ready }.
# $null only when the cluster could not be asked (see tk__lane_ready).
function Get-TkLaneReady([string]$Name) {
    $rows = Get-TkTplRows $global:TkTplDeployReady @('deployment', $Name, ('--namespace=' + (Get-TkEffectiveNamespace)), '--ignore-not-found')
    if ($null -eq $rows) { return $null }
    $r = @{ Found = $false; Want = 0; Ready = 0 }
    if ($rows.Count -eq 0) { return $r }
    $r.Found = $true
    $c = $rows[0].Split("`t")
    if ($c[0] -cmatch '^[0-9]+$') { $r.Want = [int]$c[0] }
    if ($c[$c.Count - 1] -cmatch '^[0-9]+$') { $r.Ready = [int]$c[$c.Count - 1] }
    return $r
}
# Look at the pods of the main lane before requests are sent (back) to it.
# $false - and nothing may be changed - when the main lane has no Ready pod,
# the new lane has, and the change would send MORE requests to the main lane.
# --force goes on anyway. Warns when the main lane is smaller than the new
# lane. A cluster that cannot be asked is left to the route change itself
# (see tk__lane_guard).
function Test-TkLaneGuard([string]$Svc, [int]$W) {
    if ($W -ge 100) { return $true }
    $m = Get-TkLaneReady $Svc
    if ($null -eq $m -or -not $m.Found) { return $true }
    $c = Get-TkLaneReady ($Svc + $global:TkLaneSuffix)
    if ($null -eq $c -or -not $c.Found) { return $true }
    if ($m.Ready -ge 1) {
        if ($W -eq 0 -and $m.Ready -lt $c.Ready) {
            Invoke-TkWarn @("The main lane of $Svc has $($m.Ready) Ready pod(s); the new lane ran with $($c.Ready). If an autoscaler made the main lane smaller while it had no requests, it has to grow again now.")
        }
        return $true
    }
    if ($c.Ready -lt 1) { return $true }
    $rows = Get-TkLaneRows $Svc
    if ($null -eq $rows) { return $true }
    $cur = [string](Get-TkLaneShare $rows)
    if ($cur -cmatch '^[0-9]+$' -and $W -ge [int]$cur) { return $true }
    if ($global:TkOpt['force']) {
        Invoke-TkWarn @("The main lane of $Svc has no Ready pod ($($m.Ready) Ready, $($m.Want) wanted). --force: the requests are sent there anyway and fail until a pod is Ready.")
        return $true
    }
    $global:TkS.Err = "The main lane of $Svc has no Ready pod ($($m.Ready) Ready, $($m.Want) wanted), and the new lane is the only one that answers. Requests sent to the main lane now would fail, so no route was changed. Start the main lane first - scale-deployment --name $Svc --replicas 2, or let its autoscaler start it (resume-scaled-object, update-hpa) - then run this script again. To send the requests there anyway: rollback-image-upgrade --force, or set-image-traffic --force."
    $global:TkS.Class = $global:TkE.Health; $global:TkS.Rc = 1
    return $false
}
# After the requests went back by themselves: say so when the main lane has
# no Ready pod to answer them.
function Write-TkLaneMainHint([string]$Svc) {
    $m = Get-TkLaneReady $Svc
    if ($null -ne $m -and $m.Found -and $m.Ready -lt 1) {
        Invoke-TkWarn @("The main lane of $Svc has no Ready pod ($($m.Ready) Ready, $($m.Want) wanted). Start it now: scale-deployment --name $Svc --replicas 2, or let its autoscaler start it.")
    }
}
# lane-weights SERVICE PERCENT : send PERCENT of the requests for a service to
# its new version and the rest to the current one, on every route.
function Invoke-TkLaneWeights([string[]]$A) {
    $svc = $A[0]; $w = [string]$A[1]
    Assert-TkLanePercent $w
    $w = [string][int]$w
    if ([int]$w -eq 0) { Write-TkBanner "Put the routes for $svc back: every request goes to the main lane" $true $false }
    else { Write-TkBanner "Send ${w}% of the requests for $svc to the new lane, $(100 - [int]$w)% to the main lane" $true $false }
    if (-not (Test-TkLaneGuard $svc ([int]$w))) { Stop-Tk $global:TkE.Health $global:TkS.Err }
    if (-not (Invoke-TkLaneApplyCore $svc ([int]$w))) { Stop-TkLaneFail $svc }
    Write-TkLaneSummary $svc $w
}
$global:TkTplPodRestarts = '{{range .items}}{{range .status.containerStatuses}}{{.restartCount}}{{"\n"}}{{end}}{{end}}'
# lane-gate SERVICE : is the new version healthy? Rows: state, check, detail
# (see tk_lane_gate). A check that could not be made says so.
function Invoke-TkLaneGate([string[]]$A) {
    $svc = $A[0]; $ns = Get-TkEffectiveNamespace; $cand = $svc + $global:TkLaneSuffix
    $out = New-Object System.Collections.ArrayList
    $rows = Get-TkTplRows $global:TkTplDeployReady @('deployment', $cand, "--namespace=$ns", '--ignore-not-found')
    if ($null -eq $rows) { return '' }
    if ($rows.Count -eq 0) {
        $global:TkS.Rc = 0
        return ("PROBLEM`tThe new version is deployed`tthere is no Deployment $cand in namespace $ns")
    }
    $c = $rows[0].Split("`t"); $want = 0; $ready = 0
    if ($c[0] -cmatch '^[0-9]+$') { $want = [int]$c[0] }
    if ($c[$c.Count - 1] -cmatch '^[0-9]+$') { $ready = [int]$c[$c.Count - 1] }
    if ($want -lt 1 -or $ready -lt $want) { [void]$out.Add("PROBLEM`tEvery pod of the new version is Ready`t$ready of $want") }
    else { [void]$out.Add("OK`tEvery pod of the new version is Ready`t$ready of $want") }
    $rows = Get-TkTplRows $global:TkTplPodRestarts @('pods', "--namespace=$ns", "--selector=app.kubernetes.io/instance=$cand")
    if ($null -eq $rows) { return '' }
    $restarts = 0
    foreach ($line in $rows) { if ($line -cmatch '^[0-9]+$') { $restarts += [int]$line } }
    if ($restarts -eq 0) { [void]$out.Add("OK`tNo container of the new version restarted`t0 restarts") }
    else { [void]$out.Add("PROBLEM`tNo container of the new version restarted`t$restarts restart(s)") }
    $max = [string]$global:TkOpt['max-error-rate']
    if ($max -eq '') { $max = '5' }
    if ($max -cne 'off') {
        if ($max -cnotmatch '^[0-9.]+$' -or $max -cmatch '\..*\.') {
            [void]$out.Add("PROBLEM`tFailed requests (HTTP 5xx) in the last minute`t--max-error-rate must be a number or `"off`", not `"$max`"")
        } else {
            $q = 'sum(rate(istio_requests_total{destination_service_name="' + $cand + '",destination_service_namespace="' + $ns + '",response_code=~"5.."}[1m])) / sum(rate(istio_requests_total{destination_service_name="' + $cand + '",destination_service_namespace="' + $ns + '"}[1m])) * 100'
            $rate = [string](Invoke-TkPromValue @($q))
            if ($global:TkS.Rc -ne 0) {
                [void]$out.Add("NOT CHECKED`tFailed requests (HTTP 5xx) in the last minute`tPrometheus could not be asked")
            } elseif ($rate -eq '' -or $rate -ceq 'NaN' -or $rate -cmatch '[^0-9.eE+-]') {
                [void]$out.Add("NOT CHECKED`tFailed requests (HTTP 5xx) in the last minute`tPrometheus has no request numbers for the new version yet")
            } else {
                $inv = [Globalization.CultureInfo]::InvariantCulture
                $r = 0.0; $m = 0.0
                [void][double]::TryParse($rate, [Globalization.NumberStyles]::Float, $inv, [ref]$r)
                [void][double]::TryParse($max, [Globalization.NumberStyles]::Float, $inv, [ref]$m)
                $shown = $r.ToString('0.0', $inv)
                if ($r -gt $m) { [void]$out.Add("PROBLEM`tFailed requests (HTTP 5xx) in the last minute`t${shown}% (limit ${max}%)") }
                else { [void]$out.Add("OK`tFailed requests (HTTP 5xx) in the last minute`t${shown}% (limit ${max}%)") }
            }
        }
    }
    $global:TkS.Rc = 0; $global:TkS.Err = ''
    return ($out -join "`n")
}
# lane-rollout SERVICE STEPS SECONDS : move the requests to the new version
# step by step; at the first problem everything goes back (see tk_lane_rollout).
function Invoke-TkLaneRollout([string[]]$A) {
    $svc = $A[0]; $steps = [string]$A[1]; $pause = '0'
    if ($A.Count -gt 2 -and $A[2] -ne '') { $pause = [string]$A[2] }
    if ($steps -cnotmatch '^[0-9]+(,[0-9]+)*$') { Stop-Tk $global:TkE.Args "The steps must be numbers from 1 to 100 with commas between them, for example 10,50,100 - not '$steps'." }
    if ($pause -cnotmatch '^[0-9]+$') { Stop-Tk $global:TkE.Args "The pause must be a number of seconds, not '$pause'." }
    foreach ($step in $steps.Split(',')) {
        if ($step.Length -gt 3 -or [int]$step -lt 1 -or [int]$step -gt 100) { Stop-Tk $global:TkE.Args "A step must be between 1 and 100, not $step." }
    }
    Write-TkBanner "Move the requests for $svc to the new lane in steps (${steps}%)" $true $false
    $step = ''
    foreach ($step in $steps.Split(',')) {
        $step = [string][int]$step
        Write-TkErr "Step ${step}%:"
        if (-not (Test-TkLaneGuard $svc ([int]$step))) { Stop-Tk $global:TkE.Health $global:TkS.Err }
        if (-not (Invoke-TkLaneApplyCore $svc ([int]$step))) {
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            $code = [int]$global:TkS.Class
            if ($code -eq $global:TkE.Unsupported -or $code -eq $global:TkE.NotFound) { exit $code }
            Write-TkErr 'A route could not be changed. All requests go back to the main lane.'
            if (-not (Invoke-TkLaneApplyCore $svc 0)) { Write-TkErr "HINT: the routes could not be put back either. Run rollback-image-upgrade --name $svc as soon as the cluster answers again." }
            exit $code
        }
        if ($global:TkS.LaneChanged -eq 0) { Write-TkErr "  the routes are at ${step}% already." }
        if ($global:TkOpt['dry-run']) { continue }
        if ([int]$pause -gt 0) {
            Write-TkErr "  watching the new version for $pause second(s) ..."
            Start-Sleep -Seconds ([int]$pause)
        }
        $gate = [string](Invoke-TkLaneGate @($svc))
        if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkS.Class "The new version could not be checked: $($global:TkS.Err)" }
        $problem = $false
        $lines = @($gate -split "`n" | Where-Object { $_ -ne '' })
        foreach ($line in $lines) { $c = $line.Split("`t"); if ($c[0] -ceq 'NOT CHECKED') { Write-TkErr "  not checked: $($c[1]) ($($c[2]))" } }
        foreach ($line in $lines) { $c = $line.Split("`t"); if ($c[0] -ceq 'PROBLEM') { $problem = $true } }
        if ($problem) {
            foreach ($line in $lines) { $c = $line.Split("`t"); if ($c[0] -ceq 'PROBLEM') { Write-TkErr "  PROBLEM: $($c[1]): $($c[2])" } }
            Write-TkErr 'The new version is not healthy. All requests go back to the main lane.'
            if (-not (Invoke-TkLaneApplyCore $svc 0)) { Stop-TkLaneFail $svc }
            Write-TkLaneMainHint $svc
            Stop-Tk $global:TkE.Health "The upgrade of $svc was stopped at ${step}% and every request goes to the main lane again. The new version still runs, without requests, so that you can look at it (get-image-upgrade-status). Remove it with rollback-image-upgrade."
        }
        Write-TkErr "  the new version is healthy at ${step}%."
    }
    if ($global:TkOpt['dry-run']) { Write-TkErr 'DRY RUN: the API server checked the route changes of every step. Nothing was changed.' }
    else { Write-TkErr "Done: ${step}% of the requests for $svc go to the new lane." }
}
$global:TkTplFirstImage = '{{range $i, $c := .spec.template.spec.containers}}{{if eq $i 0}}{{$c.image}}{{end}}{{end}}'
# lane-tag SERVICE [LANE] : the version (image tag) a lane runs; LANE is
# current or candidate. Empty when the lane is not deployed.
function Invoke-TkLaneTag([string[]]$A) {
    $dep = $A[0]
    if ($A.Count -gt 1 -and $A[1] -ceq 'candidate') { $dep = $A[0] + $global:TkLaneSuffix }
    $rows = Get-TkTplRows $global:TkTplFirstImage @('deployment', $dep, ('--namespace=' + (Get-TkEffectiveNamespace)), '--ignore-not-found')
    if ($null -eq $rows) { return '' }
    $global:TkS.Rc = 0
    if ($rows.Count -eq 0) { return '' }
    $img = [string]$rows[0]
    $at = $img.IndexOf('@')
    if ($at -ge 0) { $img = $img.Substring(0, $at) }
    $last = $img.Substring($img.LastIndexOf('/') + 1)
    if ($last.Contains(':')) { return $last.Substring($last.LastIndexOf(':') + 1) }
    return ''
}
# lane-exists SERVICE : Rc 0 while an upgrade is in progress, that is while the
# Helm release or the Deployment of the new-version lane exists.
function Invoke-TkLaneExists([string[]]$A) {
    $cand = $A[0] + $global:TkLaneSuffix; $ns = Get-TkEffectiveNamespace
    if (Test-TkHelmOk @('status', $cand, "--namespace=$ns")) { $global:TkS.Rc = 0; return '' }
    if ($global:TkS.Class -ne $global:TkE.NotFound) { return '' }
    $rows = Get-TkTplRows '{{.metadata.name}}' @('deployment', $cand, "--namespace=$ns", '--ignore-not-found')
    if ($null -eq $rows) { return '' }
    if ($rows.Count -gt 0) { $global:TkS.Rc = 0; return '' }
    $global:TkS.Err = ''; $global:TkS.Class = $global:TkE.NotFound; $global:TkS.Rc = 1
    return ''
}
$global:TkTplHpas = '{{range .items}}{{.metadata.name}}{{"\t"}}{{.spec.scaleTargetRef.kind}}{{"\t"}}{{.spec.scaleTargetRef.name}}{{"\t"}}{{if .spec.minReplicas}}{{.spec.minReplicas}}{{else}}1{{end}}{{"\t"}}{{.spec.maxReplicas}}{{"\n"}}{{end}}'
# lane-autoscalers SERVICE : the HorizontalPodAutoscalers that scale the main
# lane of a service, one line each, for people (KEDA makes one for every
# ScaledObject, so those are found too).
function Invoke-TkLaneAutoscalers([string[]]$A) {
    $rows = Get-TkTplRows $global:TkTplHpas @('horizontalpodautoscalers.autoscaling', ('--namespace=' + (Get-TkEffectiveNamespace)))
    if ($null -eq $rows) { return '' }
    $out = @()
    foreach ($line in $rows) {
        $c = $line.Split("`t")
        if ($c.Count -lt 3 -or $c[1] -cne 'Deployment' -or $c[2] -cne $A[0]) { continue }
        $min = ''; $max = ''
        if ($c.Count -gt 3) { $min = $c[3] }
        if ($c.Count -gt 4) { $max = $c[4] }
        $out += "HorizontalPodAutoscaler $($c[0]) keeps $($A[0]) between $min and $max pod(s)"
    }
    $global:TkS.Rc = 0
    return ($out -join "`n")
}
$global:TkTplReplicas = '{{if .spec.replicas}}{{.spec.replicas}}{{else}}0{{end}}'
# lane-replicas SERVICE : pods for the new-version lane: as many as the
# current lane wants, and never fewer than two.
function Invoke-TkLaneReplicas([string[]]$A) {
    $rows = Get-TkTplRows $global:TkTplReplicas @('deployment', $A[0], ('--namespace=' + (Get-TkEffectiveNamespace)))
    if ($null -eq $rows) { return '' }
    $n = 0
    if ($rows.Count -gt 0 -and $rows[0] -cmatch '^[0-9]+$') { $n = [int]$rows[0] }
    if ($n -lt 2) { $n = 2 }
    $global:TkS.Rc = 0
    return [string]$n
}
# helm-values-file RELEASE : write the values a release was installed with
# into a private temporary file and return its path ('' on failure).
function Invoke-TkHelmValuesFile([string[]]$A) {
    $rel = $A[0]
    $file = (New-TkTmpFile "values-$rel") + '.yaml'
    $out = (Invoke-TkHelmCore $false @('get', 'values', $rel, ('--namespace=' + (Get-TkEffectiveNamespace)), '-o', 'yaml')) -join "`n"
    if ($global:TkS.Rc -ne 0) { return '' }
    # A release installed without any value prints the word null.
    if (($out -replace '[ \r\n]', '') -ceq 'null') { $out = '{}' }
    Set-TkFileText $file ($out + "`n")
    $global:TkS.ValuesFile = $file
    return $file
}
$global:TkTplLaneSource = '{{if .metadata.labels}}{{index .metadata.labels "helm.sh/chart"}}{{end}}{{"\t"}}{{if .spec.template.metadata.labels}}{{index .spec.template.metadata.labels "app.kubernetes.io/name"}}{{end}}{{"\t"}}{{.spec.template.spec.serviceAccountName}}'
# lane-start SERVICE TAG : deploy the new version next to the current one as
# its own Helm release SERVICE-candidate (see tk_lane_start).
function Invoke-TkLaneStart([string[]]$A) {
    $svc = $A[0]; $tag = [string]$A[1]; $ns = Get-TkEffectiveNamespace; $cand = $svc + $global:TkLaneSuffix
    if (-not (Test-TkImagesTag $tag)) { Stop-Tk $global:TkE.Args "'$tag' is not a version. Give a fixed image tag such as 1.0.1 (never 'latest')." }
    if (-not (Test-TkImagesFile)) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    $image = Get-TkImagesValue $svc 'image'
    $rows = Get-TkTplRows $global:TkTplLaneSource @('deployment', $svc, "--namespace=$ns")
    if ($null -eq $rows) {
        if ($global:TkS.Err -cmatch 'NotFound|not found') { Stop-Tk $global:TkE.NotFound "$svc is not deployed in namespace $ns (no Deployment $svc). Deploy it first; an upgrade needs a running version." }
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        Write-TkKubeHint $global:TkS.Class
        exit $global:TkS.Class
    }
    $line = ''
    if ($rows.Count -gt 0) { $line = ([string]$rows[0]).Replace('<no value>', '') }
    $c = @($line.Split("`t")) + @('', '', '')
    $chart = $c[0]; $appname = $c[1]; $sa = $c[2]
    if (-not $chart.StartsWith($global:TkLaneChart + '-', [StringComparison]::Ordinal)) {
        Stop-Tk $global:TkE.Unsupported "$svc was not installed with the chart helm/$($global:TkLaneChart) (its label helm.sh/chart is '$chart'). The upgrade with two lanes copies a release of that chart; other workloads need their own upgrade."
    }
    if (-not $appname) { $appname = $svc }
    if (-not $sa) { $sa = 'default' }
    $vf = [string](Invoke-TkHelmValuesFile @($svc))
    if ($global:TkS.Rc -ne 0) {
        if ($global:TkS.Class -eq $global:TkE.NotFound) { Stop-Tk $global:TkE.NotFound "There is no Helm release $svc in namespace $ns. The upgrade copies the settings of that release." }
        if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
        exit $global:TkS.Class
    }
    $n = [string]$global:TkOpt['replicas']
    if (-not $n) {
        $n = [string](Invoke-TkLaneReplicas @($svc))
        if ($global:TkS.Rc -ne 0) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    }
    if ([int]$n -lt 2) { Invoke-TkWarn @("The new version runs with one pod only (--replicas $n): it is not highly available while it takes requests.") }
    $cf = (New-TkTmpFile "lane-$svc") + '.yaml'
    $y = @(
        '# Written by start-image-upgrade: what makes this release the new-version lane.',
        ('nameOverride: "' + $appname + '"'), ('fullnameOverride: "' + $cand + '"'),
        'image:', ('  repository: "' + $image + '"'), ('  tag: "' + $tag + '"'), '  digest: ""',
        ('replicaCount: ' + $n), 'autoscaling:', '  enabled: false',
        'serviceAccount:', '  create: false', ('  name: "' + $sa + '"'),
        'podLabels:', '  tk.toolkit/lane: candidate')
    Set-TkFileText $cf (($y -join "`n") + "`n")
    Write-TkErr "New version: ${image}:$tag with $n pod(s), next to the current version of $svc. It gets no requests yet."
    $saved = $global:TkOpt['values']
    if ($saved) { $global:TkOpt['values'] = $vf + "`n" + [string]$saved } else { $global:TkOpt['values'] = $vf }
    Invoke-TkHelmInstall @($cand, [IO.Path]::Combine($global:TkRoot, 'helm', $global:TkLaneChart), $ns, '', "--values=$cf")
    $global:TkOpt['values'] = $saved
}
# lane-promote SERVICE TAG : upgrade the main Helm release of a service to the
# image version TAG and keep all its other settings (see tk_lane_promote).
function Invoke-TkLanePromote([string[]]$A) {
    $svc = $A[0]; $tag = [string]$A[1]
    if (-not (Test-TkImagesTag $tag)) { Stop-Tk $global:TkE.Args "'$tag' is not a version. Give a fixed image tag such as 1.0.1 (never 'latest')." }
    if (-not (Test-TkImagesFile)) { Stop-Tk $global:TkS.Class $global:TkS.Err }
    $image = Get-TkImagesValue $svc 'image'
    $savedValues = $global:TkOpt['values']; $savedUndo = $global:TkOpt['rollback-on-failure']
    $global:TkOpt['values'] = ''; $global:TkOpt['rollback-on-failure'] = $true
    Invoke-TkHelmInstall @($svc, [IO.Path]::Combine($global:TkRoot, 'helm', $global:TkLaneChart), (Get-TkEffectiveNamespace), '', '--reuse-values',
        "--set-string=image.repository=$image", "--set-string=image.tag=$tag", '--set-string=image.digest=')
    $global:TkOpt['values'] = $savedValues; $global:TkOpt['rollback-on-failure'] = $savedUndo
}
# lane-remove SERVICE [SECONDS] : remove the new-version lane (its Helm release
# with Deployment, Service and pods) after waiting SECONDS.
function Invoke-TkLaneRemove([string[]]$A) {
    $svc = $A[0]; $wait = '0'
    if ($A.Count -gt 1 -and $A[1] -ne '') { $wait = [string]$A[1] }
    $ns = Get-TkEffectiveNamespace; $cand = $svc + $global:TkLaneSuffix
    if ($wait -cnotmatch '^[0-9]+$') { Stop-Tk $global:TkE.Args "The waiting time must be a number of seconds, not '$wait'." }
    if (-not (Test-TkHelmOk @('status', $cand, "--namespace=$ns"))) {
        if ($global:TkS.Class -ne $global:TkE.NotFound) {
            if ($global:TkS.Err) { Write-TkErr $global:TkS.Err }
            Write-TkKubeHint $global:TkS.Class
            exit $global:TkS.Class
        }
        Write-TkErr "There is no new-version lane of $svc in namespace $ns (no Helm release $cand). Nothing to remove."
        return
    }
    if ($global:TkOpt['dry-run']) {
        Write-TkErr "DRY RUN: would remove the Helm release $cand (the Deployment, Service and pods of the new-version lane). Nothing was removed."
        return
    }
    if ([int]$wait -gt 0) {
        Write-TkErr "Waiting $wait second(s) so that requests on their way to $cand can finish ..."
        Start-Sleep -Seconds ([int]$wait)
    }
    $secs = 300
    if ($global:TkOpt['timeout']) { $secs = [int]$global:TkOpt['timeout'] }
    [void](Invoke-TkHelmCore $true @('uninstall', $cand, "--namespace=$ns", '--wait', "--timeout=${secs}s"))
    Write-TkErr "Removed the new-version lane $cand (Helm release, Deployment, Service and pods)."
}
