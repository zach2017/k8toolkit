# =============================================================================
# Tk.Config.ps1 - configuration profiles and pinned versions.
#
# Precedence (highest first):
#   1. command-line arguments
#   2. environment variables (TK_<KEY> first, then <KEY>)
#   3. the selected profile file  config\<profile>.env
#   4. project defaults           config\defaults.env
#
# Files are parsed as plain KEY=VALUE text and are never executed.
# =============================================================================

function Get-TkConfigDir {
    if ($env:TK_CONFIG_DIR) { return $env:TK_CONFIG_DIR }
    return [IO.Path]::Combine($global:TkRoot, 'config')
}
function Read-TkConfigFile([string]$File, [string]$Label) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return $false }
    foreach ($raw in [IO.File]::ReadAllLines($File)) {
        $line = $raw.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        if ($line.StartsWith('export ')) { $line = $line.Substring(7) }
        $eq = $line.IndexOf('=')
        if ($eq -lt 1) { Write-TkLog 'WARN' "Ignoring malformed line in ${File}: $line"; continue }
        $key = $line.Substring(0, $eq).Trim()
        if ($key -cnotmatch '^[A-Za-z_][A-Za-z0-9_]*$') { Write-TkLog 'WARN' "Ignoring invalid key in ${File}: $key"; continue }
        $value = $line.Substring($eq + 1).Trim()
        if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
            $value = $value.Substring(1, $value.Length - 2)
        } else {
            $hash = $value.IndexOf(' #')
            if ($hash -ge 0) { $value = $value.Substring(0, $hash).Trim() }
        }
        $global:TkS.Cfg[$key] = $value
        $global:TkS.CfgSrc[$key] = $Label
        if (-not $global:TkS.CfgKeys.Contains($key)) { [void]$global:TkS.CfgKeys.Add($key) }
    }
    return $true
}
# Get-TkCfg KEY [FALLBACK] : effective value of a configuration key.
function Get-TkCfg([string]$Key, [string]$Fallback = '') {
    $v = [Environment]::GetEnvironmentVariable("TK_$Key")
    if ($v) { return $v }
    $v = [Environment]::GetEnvironmentVariable($Key)
    if ($v) { return $v }
    if ($global:TkS.Cfg.ContainsKey($Key) -and $global:TkS.Cfg[$Key]) { return $global:TkS.Cfg[$Key] }
    return $Fallback
}
function Get-TkCfgSource([string]$Key) {
    if ([Environment]::GetEnvironmentVariable("TK_$Key")) { return "environment (TK_$Key)" }
    if ([Environment]::GetEnvironmentVariable($Key)) { return "environment ($Key)" }
    if ($global:TkS.CfgSrc.ContainsKey($Key)) { return $global:TkS.CfgSrc[$Key] }
    return 'unset'
}
function Import-TkConfig {
    $dir = Get-TkConfigDir
    if (-not (Read-TkConfigFile ([IO.Path]::Combine($dir, 'defaults.env')) 'defaults.env')) { Write-TkDebug 'No config/defaults.env found.' }
    $prof = [string]$global:TkOpt['profile']
    if (-not $prof) { $prof = [string]$env:TK_PROFILE }
    $active = [IO.Path]::Combine($dir, '.active-profile')
    if (-not $prof -and (Test-Path -LiteralPath $active -PathType Leaf)) {
        $first = @([IO.File]::ReadAllLines($active))
        if ($first.Count -gt 0) { $prof = $first[0].Trim() }
    }
    if ($prof) {
        if ($prof -cnotmatch '^[A-Za-z0-9._-]+$') { Stop-Tk $global:TkE.Args "Invalid profile name: $prof" }
        $global:TkS.ProfileName = $prof
        $real = [IO.Path]::Combine($dir, "$prof.env"); $example = [IO.Path]::Combine($dir, "$prof.env.example")
        if (Test-Path -LiteralPath $real -PathType Leaf) { $global:TkS.ProfileFile = $real }
        elseif (Test-Path -LiteralPath $example -PathType Leaf) {
            $global:TkS.ProfileFile = $example
            Write-TkDebug "Profile ${profile}: using the example file. Run initialize-config to create your own copy."
        } else {
            Stop-Tk $global:TkE.Config "Profile '$prof' not found in $dir. Run list-config-profiles to see the choices."
        }
        [void](Read-TkConfigFile $global:TkS.ProfileFile "profile $prof")
    }
    if ($global:TkOpt['debug']) { $global:TkS.LogLevel = 'DEBUG' }
    elseif ($global:TkOpt['verbose']) { $global:TkS.LogLevel = 'INFO' }
    else { $global:TkS.LogLevel = Get-TkCfg 'LOG_LEVEL' 'INFO' }
    Initialize-TkColor
}
# Get-TkYaml2 FILE SECTION FIELD : read "section:`n  field: value" from a simple
# two-level YAML file (config\versions.yaml, config\repositories.yaml).
function Get-TkYaml2([string]$File, [string]$Section, [string]$Field) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return $null }
    $cur = ''
    foreach ($line in [IO.File]::ReadAllLines($File)) {
        if ($line -cmatch '^([A-Za-z0-9_.-]+):[ \t]*(#.*)?$') { $cur = $Matches[1]; continue }
        if ($cur -ceq $Section -and $line -cmatch '^[ \t]+([A-Za-z0-9_.-]+):[ \t]*(.*)$') {
            if ($Matches[1] -cne $Field) { continue }
            $v = $Matches[2]
            if ($v.StartsWith('"')) { $v = $v.Substring(1); $q = $v.IndexOf('"'); if ($q -ge 0) { $v = $v.Substring(0, $q) } }
            elseif ($v.StartsWith("'")) { $v = $v.Substring(1); $q = $v.IndexOf("'"); if ($q -ge 0) { $v = $v.Substring(0, $q) } }
            else { $v = ($v -replace '[ \t]+#.*$', '').TrimEnd() }
            return $v
        }
    }
    return $null
}
function Get-TkYaml2Sections([string]$File) {
    $out = @()
    foreach ($line in [IO.File]::ReadAllLines($File)) { if ($line -cmatch '^([A-Za-z0-9_.-]+):[ \t]*(#.*)?$') { $out += $Matches[1] } }
    return $out
}
# Get-TkVer COMPONENT FIELD : pinned value from config\versions.yaml.
function Get-TkVer([string]$Component, [string]$Field) {
    $v = Get-TkYaml2 ([IO.Path]::Combine((Get-TkConfigDir), 'versions.yaml')) $Component $Field
    if ($null -eq $v) { Stop-Tk $global:TkE.Config "config/versions.yaml has no '$Field' for component '$Component'." }
    return $v
}
function Get-TkVerOptional([string]$Component, [string]$Field) {
    return (Get-TkYaml2 ([IO.Path]::Combine((Get-TkConfigDir), 'versions.yaml')) $Component $Field)
}
