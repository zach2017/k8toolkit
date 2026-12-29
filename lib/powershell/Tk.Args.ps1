# =============================================================================
# Tk.Args.ps1 - declaring, parsing and validating command-line arguments, and
# the help system. Option values live in the $Opt hashtable ($Opt['namespace']).
# Flags hold $true or $false.
# =============================================================================

# Add-TkArg NAME KIND DEFAULT VALIDATOR REQUIRED DESCRIPTION
function Add-TkArg([string]$Name, [string]$Kind, [string]$Default, [string]$Valid, [int]$Required, [string]$Desc) {
    [void]$global:TkS.ArgNames.Add($Name)
    $global:TkS.Args[$Name] = @{ Kind = $Kind; Default = $Default; Valid = $Valid; Required = [bool]$Required; Desc = $Desc; Set = $false }
    if ($Kind -eq 'flag') { $global:TkOpt[$Name] = $false } else { $global:TkOpt[$Name] = '' }
}
# Add-TkStd NAME... : declare well-known arguments with their standard meaning.
function Add-TkStd([string[]]$Names) {
    foreach ($n in $Names) {
        switch ($n) {
            'namespace'      { Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)' }
            'all-namespaces' { Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace' }
            'context'        { Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else current context)' }
            'kubeconfig'     { Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file' }
            'timeout'        { Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m' }
            'output-file'    { Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file' }
            'selector'       { Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector, for example app=grocery-api' }
            'watch'          { Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout' }
            'interval'       { Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes' }
            'dry-run'        { Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it' }
            'yes'            { Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting' }
            'fail-on-warning' { Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found' }
            'platform'       { Add-TkArg 'platform' 'value' '@CFG:PLATFORM' 'enum:docker-desktop,kind,aks,generic,onprem,airgap' 0 'Target platform' }
            'cluster'        { Add-TkArg 'cluster' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Cluster name' }
            'values'         { Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)' }
            'chart-version'  { Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)' }
            'subscription'   { Add-TkArg 'subscription' 'value' '@CFG:AZURE_SUBSCRIPTION_ID' 'str' 0 'Azure subscription name or ID' }
            'resource-group' { Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'azname' 0 'Azure resource group' }
            'registry'       { Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'azname' 0 'Azure Container Registry name' }
            default { Stop-Tk $global:TkE.General "Library error: unknown standard argument '$n'." }
        }
    }
}
# Initialize-Tk META HELP : remember script metadata and declare global arguments.
function Initialize-Tk([hashtable]$Meta, [string]$Help) {
    $global:TkS.Meta = $Meta
    $global:TkS.Help = $Help -replace "`r", ''
    Add-TkArg 'help' 'flag' '' '' 0 'Show this help and exit'
    Add-TkArg 'version' 'flag' '' '' 0 'Show the script version and exit'
    Add-TkArg 'examples' 'flag' '' '' 0 'Show usage examples and exit'
    Add-TkArg 'explain' 'flag' '' '' 0 'Explain what the script does and exit'
    Add-TkArg 'profile' 'value' '' 'name' 0 'Configuration profile (kind, aks, generic, ...)'
    Add-TkArg 'verbose' 'flag' '' '' 0 'Show additional details'
    Add-TkArg 'debug' 'flag' '' '' 0 'Show diagnostic information (commands that run)'
    Add-TkArg 'no-color' 'flag' '' '' 0 'Disable terminal colors'
    Add-TkArg 'non-interactive' 'flag' '' '' 0 'Never prompt; fail instead of asking'
}

# --- Help ------------------------------------------------------------------------------
function Show-TkHelp { Write-Output ($global:TkS.Help -split "`n") }
function Get-TkHelpSection([string[]]$Headings) {
    $show = $false
    foreach ($line in ($global:TkS.Help -split "`r?`n")) {
        if ($line -cmatch '^[A-Z][A-Z /-]*$') { $show = ($Headings -ccontains $line) }
        if ($line -cmatch '^=+$') { continue }
        if ($show) { Write-Output $line }
    }
}
function Stop-TkUsage([string]$Text) {
    Write-TkLog 'ERROR' $Text
    Write-TkErr "Try: $($global:TkS.Meta.Name) --help"
    exit $global:TkE.Args
}
function Set-TkOptValue([string]$Name, $Value) {
    if (-not $global:TkS.Args.ContainsKey($Name)) { Stop-TkUsage "Unknown option: --$Name" }
    $spec = $global:TkS.Args[$Name]
    if ($spec.Kind -eq 'multi' -and $spec.Set) { $global:TkOpt[$Name] = [string]$global:TkOpt[$Name] + "`n" + [string]$Value }
    else { $global:TkOpt[$Name] = $Value }
    $spec.Set = $true
}
function Test-TkWasSet([string]$Name) { return ($global:TkS.Args.ContainsKey($Name) -and $global:TkS.Args[$Name].Set) }

# Read-TkArgs ARGS : read the command line, apply configuration, validate.
function Read-TkArgs([object[]]$Raw) {
    $list = New-Object System.Collections.ArrayList
    foreach ($r in @($Raw)) { if ($r -is [array]) { [void]$list.Add(($r -join ',')) } elseif ($null -ne $r) { [void]$list.Add([string]$r) } }
    # Help and friends win over everything else, even invalid arguments.
    $mode = ''
    foreach ($a in $list) {
        if ($a -ceq '--') { break }
        if ($a -ceq '-h' -or $a -ceq '--help' -or $a -ceq '/?') { $mode = 'help'; break }
        if (-not $mode) {
            if ($a -ceq '--version') { $mode = 'version' } elseif ($a -ceq '--examples') { $mode = 'examples' } elseif ($a -ceq '--explain') { $mode = 'explain' }
        }
    }
    if ($mode) {
        switch ($mode) {
            'help' { Show-TkHelp }
            'version' { Write-Output "$($global:TkS.Meta.Name) $($global:TkVersion)" }
            'examples' { Write-Output "$($global:TkS.Meta.Name) - examples"; Write-Output ''; Get-TkHelpSection @('EXAMPLES') }
            'explain' { Write-Output "$($global:TkS.Meta.Name) - what this script does"; Write-Output ''; Get-TkHelpSection @('PURPOSE', 'SIMPLE EXPLANATION', 'WHAT IT RUNS', 'SAFETY') }
        }
        exit 0
    }
    $short = @{ '-n' = 'namespace'; '-o' = 'output'; '-l' = 'selector'; '-f' = 'file'; '-A' = 'all-namespaces'; '-y' = 'yes' }
    $i = 0
    while ($i -lt $list.Count) {
        $a = [string]$list[$i]
        if ($a -ceq '--') {
            if ($i + 1 -lt $list.Count) { $global:TkS.Positional = @($list[($i + 1)..($list.Count - 1)]) }
            break
        } elseif ($a -cmatch '^--([^=]+)=(.*)$') {
            $name = $Matches[1]; $val = $Matches[2]
            if (-not $global:TkS.Args.ContainsKey($name)) { Stop-TkUsage "Unknown option: --$name" }
            if ($global:TkS.Args[$name].Kind -eq 'flag') {
                if ($val -match '^(true|1|yes)$') { Set-TkOptValue $name $true }
                elseif ($val -match '^(false|0|no)$') { Set-TkOptValue $name $false }
                else { Stop-TkUsage "Option --$name is a flag; use --$name or --$name=true|false" }
            } else { Set-TkOptValue $name $val }
        } elseif ($a.StartsWith('--')) {
            $name = $a.Substring(2)
            if (-not $global:TkS.Args.ContainsKey($name)) { Stop-TkUsage "Unknown option: $a" }
            if ($global:TkS.Args[$name].Kind -eq 'flag') { Set-TkOptValue $name $true }
            else {
                if ($i + 1 -ge $list.Count) { Stop-TkUsage "Option $a needs a value." }
                $i++
                Set-TkOptValue $name ([string]$list[$i])
            }
        } elseif ($short.ContainsKey($a) -and ($short.Keys -ccontains $a)) {
            $name = $short[$a]
            if (-not $global:TkS.Args.ContainsKey($name)) { Stop-TkUsage "Unknown option: $a" }
            if ($global:TkS.Args[$name].Kind -eq 'flag') { Set-TkOptValue $name $true }
            else {
                if ($i + 1 -ge $list.Count) { Stop-TkUsage "Option $a needs a value." }
                $i++
                Set-TkOptValue $name ([string]$list[$i])
            }
        } elseif ($a.StartsWith('-') -and $a.Length -gt 1) {
            Stop-TkUsage "Unknown option: $a"
        } else {
            if ($global:TkS.AllowPositional) { $global:TkS.Positional += $a }
            else { Stop-TkUsage "Unexpected argument: $a  (options start with --)" }
        }
        $i++
    }
    # Settings inherited from an orchestration script through the environment.
    if ($env:TK_ASSUME_YES -eq '1' -and $global:TkS.Args.ContainsKey('yes') -and -not $global:TkS.Args['yes'].Set) { $global:TkOpt['yes'] = $true }
    if ($env:TK_DRY_RUN -eq '1' -and $global:TkS.Args.ContainsKey('dry-run') -and -not $global:TkS.Args['dry-run'].Set) { $global:TkOpt['dry-run'] = $true }
    if ($env:TK_NON_INTERACTIVE -eq '1') { $global:TkOpt['non-interactive'] = $true }
    if ($env:TK_DEBUG -eq '1') { $global:TkOpt['debug'] = $true }
    Import-TkConfig
    # Defaults
    foreach ($name in $global:TkS.ArgNames) {
        $spec = $global:TkS.Args[$name]
        if ($spec.Set -or -not $spec.Default -or $global:TkOpt[$name]) { continue }
        if ($spec.Default.StartsWith('@CFG:')) {
            $val = Get-TkCfg $spec.Default.Substring(5)
            if ($spec.Valid.StartsWith('enum:')) {
                $allowed = $spec.Valid.Substring(5).Split(',')
                if ($allowed -cnotcontains $val) { $val = $allowed[0] }
            }
            $global:TkOpt[$name] = $val
        } else { $global:TkOpt[$name] = $spec.Default }
    }
    # Validation
    foreach ($name in $global:TkS.ArgNames) {
        $spec = $global:TkS.Args[$name]; $val = $global:TkOpt[$name]
        if ($spec.Required -and -not $val) { Stop-TkUsage "Missing required option: --$name  ($($spec.Desc))" }
        if ($val -and $spec.Valid -and $spec.Kind -ne 'flag') {
            if ($spec.Kind -eq 'multi') { foreach ($item in ([string]$val -split "`n")) { if ($item) { Test-TkValue $name $spec.Valid $item } } }
            else { Test-TkValue $name $spec.Valid ([string]$val) }
        }
    }
    if ($global:TkOpt['all-namespaces'] -and (Test-TkWasSet 'namespace')) { Stop-TkUsage 'Use either --namespace or --all-namespaces, not both.' }
    if ($global:TkOpt['all-namespaces']) { $global:TkOpt['namespace'] = '' }
    if ($global:TkOpt['timeout']) { $global:TkOpt['timeout'] = ConvertTo-TkSeconds ([string]$global:TkOpt['timeout']) }
}

# Test-TkValue NAME RULE VALUE : stop with exit code 2 when VALUE breaks RULE.
function Test-TkValue([string]$Name, [string]$Rule, [string]$V) {
    if ($V -match "[`r`n]") { Stop-TkUsage "Invalid value for --${Name}: line breaks are not allowed." }
    $ok = $true; $why = ''
    switch -Regex ($Rule) {
        '^(str|path|regex|)$' { break }
        '^int$' { $ok = $V -cmatch '^[0-9]+$'; $why = 'expected a whole number'; break }
        '^posint$' { $ok = ($V -cmatch '^[0-9]+$') -and ($V -cnotmatch '^0+$'); $why = 'expected a number greater than zero'; break }
        '^port$' { $ok = ($V -cmatch '^[0-9]{1,5}$') -and ([int]$V -ge 1) -and ([int]$V -le 65535); $why = 'expected a port between 1 and 65535'; break }
        '^label$' { $ok = ($V -cmatch '^[a-z0-9]([-a-z0-9]*[a-z0-9])?$') -and ($V.Length -le 63); $why = 'expected lower-case letters, digits and dashes (max 63), for example demo'; break }
        '^k8sname$' { $ok = ($V -cmatch '^[a-z0-9]([-a-z0-9.]*[a-z0-9])?$') -and ($V.Length -le 253); $why = 'expected a Kubernetes name: lower-case letters, digits, dashes and dots'; break }
        '^name$' { $ok = $V -cmatch '^[A-Za-z0-9]([A-Za-z0-9._-]*[A-Za-z0-9])?$'; $why = 'expected letters, digits, dots, dashes or underscores'; break }
        '^azname$' { $ok = $V -cmatch '^[A-Za-z0-9][A-Za-z0-9._()-]*$'; $why = 'expected an Azure resource name'; break }
        '^ctx$' { $ok = $V -cmatch '^[A-Za-z0-9][A-Za-z0-9@:._/+=-]*$'; $why = 'expected a kubeconfig context name'; break }
        '^selector$' { $ok = $V -cmatch '^[A-Za-z0-9_.,=!()/ -]+$'; $why = 'expected a label selector such as app=web,tier!=cache'; break }
        '^kv$' { $ok = $V -cmatch '^[A-Za-z_][A-Za-z0-9_./-]*=.*$'; $why = 'expected KEY=VALUE'; break }
        '^duration$' { $ok = ($V -cmatch '^[0-9]+$') -or ($V -cmatch '^([0-9]+[smhd])+$'); $why = 'expected seconds or a duration such as 30s, 5m or 1h'; break }
        '^file$' { $ok = Test-Path -LiteralPath $V -PathType Leaf; $why = 'file not found or not readable'; break }
        '^dir$' { $ok = Test-Path -LiteralPath $V -PathType Container; $why = 'directory not found'; break }
        '^host$' { $ok = $V -cmatch '^(\*\.)?[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$'; $why = 'expected a host name such as app.demo.local'; break }
        '^url$' { $ok = $V -cmatch '^https?://\S+$'; $why = 'expected a URL starting with http:// or https://'; break }
        '^image$' { $ok = $V -cmatch '^[A-Za-z0-9][A-Za-z0-9._/:@-]*$'; $why = 'expected an image reference such as registry.example.com/app'; break }
        '^version$' { $ok = $V -cmatch '^v?[0-9][A-Za-z0-9.+_-]*$'; $why = 'expected a version such as 1.2.3'; break }
        '^quantity$' { $ok = $V -cmatch '^[0-9]+(\.[0-9]+)?(m|k|M|G|T|Ki|Mi|Gi|Ti)?$'; $why = 'expected a Kubernetes quantity such as 250m or 512Mi'; break }
        '^time$' { $ok = $V -cmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$'; $why = 'expected an RFC 3339 time such as 2026-01-01T12:00:00Z'; break }
        '^path-abs$' { $ok = $V.StartsWith('/'); $why = 'expected a path starting with /'; break }
        '^enum:' { $allowed = $Rule.Substring(5).Split(','); $ok = $allowed -ccontains $V; $why = "expected one of: $($Rule.Substring(5))"; break }
        default { Stop-Tk $global:TkE.General "Library error: unknown validator '$Rule' for --$Name." }
    }
    if (-not $ok) {
        if (Test-TkSecretKey $Name) { Stop-TkUsage "Invalid value for --${Name}: $why." }
        else { Stop-TkUsage "Invalid value for --${Name}: '$V' ($why)." }
    }
}

# --- Verbs -------------------------------------------------------------------------------
function Invoke-TkRequire([string[]]$A) { foreach ($n in $A) { if (-not $global:TkOpt[$n]) { Stop-TkUsage "Missing required option: --$n" } } }
function Invoke-TkOneof([string[]]$A) {
    foreach ($n in $A) { if ($global:TkOpt[$n]) { return } }
    Stop-TkUsage ('Give at least one of:' + (($A | ForEach-Object { " --$_" }) -join ''))
}
function Invoke-TkConflict([string[]]$A) {
    if ($global:TkOpt[$A[0]] -and $global:TkOpt[$A[1]]) { Stop-TkUsage "Options --$($A[0]) and --$($A[1]) cannot be used together." }
}
function Invoke-TkExplicit([string[]]$A) {
    foreach ($n in $A) {
        if (-not (Test-TkWasSet $n)) { Stop-TkUsage "For safety, --$n must be given on the command line for this operation (profile defaults are not used)." }
    }
}
# Get-TkItems VALUE : items of a repeatable option as an array.
function Get-TkItems($Value) {
    if (-not $Value) { return @() }
    return @(([string]$Value -split "`n") | Where-Object { $_ -ne '' })
}
